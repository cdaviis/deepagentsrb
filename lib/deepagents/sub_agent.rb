require_relative 'errors'
require_relative 'state'

module DeepAgents
  # SubAgent class for creating and managing sub-agents
  class SubAgent
    attr_reader :name, :instructions, :tools, :model, :state

    def initialize(name, instructions, tools = [], model = nil)
      raise ArgumentError, "Sub-agent name cannot be nil or empty" if name.nil? || name.empty?
      raise ArgumentError, "Sub-agent instructions cannot be nil or empty" if instructions.nil? || instructions.empty?
      
      @name = name
      @instructions = instructions
      @tools = tools
      @model = model
      @state = DeepAgentState.new
    end

    def run(input, max_iterations = 10)
      raise ArgumentError, "Model must be provided to run the sub-agent" unless @model
      
      prompt = build_prompt(input)
      iterations = 0
      messages = []
      
      while iterations < max_iterations
        iterations += 1
        
        response = @model.generate(prompt, @tools)
        
        if response[:tool_calls] && !response[:tool_calls].empty?
          tool_call = response[:tool_calls].first
          tool_name = tool_call[:name]
          tool_args = tool_call[:arguments]
          
          tool = find_tool(tool_name)
          result = execute_tool(tool, tool_args)
          
          messages << { role: "assistant", content: "I'll use the #{tool_name} tool." }
          messages << { role: "system", content: "Tool result: #{result}" }
          
          prompt = build_prompt(input, messages)
        else
          messages << { role: "assistant", content: response[:content] }
          break
        end
      end
      
      if iterations >= max_iterations
        raise MaxIterationsError.new(max_iterations)
      end
      
      # Return the final response
      messages.last[:content]
    end

    private

    def build_prompt(input, messages = [])
      prompt = "You are a sub-agent named #{@name} with the following instructions:\n\n"
      prompt += "#{@instructions}\n\n"
      
      if @tools && !@tools.empty?
        prompt += "You have access to the following tools:\n\n"
        
        @tools.each do |tool|
          prompt += "#{tool.name}: #{tool.description}\n"
          prompt += "Parameters: #{tool.parameters.join(', ')}\n\n"
        end
      end
      
      prompt += "Input: #{input}\n\n"
      
      if messages && !messages.empty?
        prompt += "Previous messages:\n\n"
        
        messages.each do |message|
          prompt += "#{message[:role]}: #{message[:content]}\n\n"
        end
      end
      
      prompt
    end

    def find_tool(name)
      tool = @tools.find { |t| t.name == name }
      raise ToolNotFoundError.new(name) unless tool
      tool
    end

    def execute_tool(tool, args)
      begin
        if args.is_a?(Hash)
          tool.call(**args)
        else
          tool.call(args)
        end
      rescue => e
        "Error executing tool: #{e.message}"
      end
    end
  end

  # SubAgentRegistry class for managing sub-agents
  class SubAgentRegistry
    def initialize
      @agents = {}
    end

    def register(agent)
      raise ArgumentError, "Agent must be a SubAgent instance" unless agent.is_a?(SubAgent)
      @agents[agent.name] = agent
    end

    def get(name)
      agent = @agents[name]
      raise SubAgentNotFoundError.new(name) unless agent
      agent
    end

    def list
      @agents.values
    end

    def names
      @agents.keys
    end
  end
end
