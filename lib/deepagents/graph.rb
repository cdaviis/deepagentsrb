require_relative 'errors'
require_relative 'state'
require_relative 'tools'
require_relative 'sub_agent'
require 'langgraph_rb'

module DeepAgents
  # ReactAgent class for implementing the React pattern
  class ReactAgent
    attr_reader :tools, :instructions, :model, :state

    def initialize(tools, instructions, model, state_schema = nil)
      @tools = tools
      @instructions = instructions
      @model = model
      @state = DeepAgentState.new
      @tool_registry = ToolRegistry.new
      
      # Register tools
      tools.each do |tool|
        @tool_registry.register(tool)
      end
    end

    def run(max_iterations = 10)
      iterations = 0
      messages = []
      
      while iterations < max_iterations
        iterations += 1
        
        prompt = build_prompt(messages)
        response = @model.generate(prompt, @tools)
        
        if response[:tool_calls] && !response[:tool_calls].empty?
          tool_call = response[:tool_calls].first
          tool_name = tool_call[:name]
          tool_args = tool_call[:arguments]
          
          begin
            tool = @tool_registry.get(tool_name)
            result = execute_tool(tool, tool_args)
            
            messages << { role: "assistant", content: "I'll use the #{tool_name} tool." }
            messages << { role: "system", content: "Tool result: #{result}" }
          rescue => e
            messages << { role: "system", content: "Error: #{e.message}" }
          end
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

    def build_prompt(messages)
      prompt = "You are a deep agent with the following instructions:\n\n"
      prompt += "#{@instructions}\n\n"
      
      if @tools && !@tools.empty?
        prompt += "You have access to the following tools:\n\n"
        
        @tools.each do |tool|
          prompt += "#{tool.name}: #{tool.description}\n"
          prompt += "Parameters: #{tool.parameters.join(', ')}\n\n"
        end
      end
      
      if @state && !@state.to_h.empty?
        prompt += "Current state:\n\n"
        prompt += "Todos:\n"
        
        @state.todos.each_with_index do |todo, index|
          prompt += "#{index + 1}. [#{todo.status}] #{todo.content}\n"
        end
        
        prompt += "\n"
        
        if !@state.files.empty?
          prompt += "Files:\n"
          @state.files.each do |path, content|
            prompt += "- #{path}\n"
          end
          prompt += "\n"
        end
      end
      
      if messages && !messages.empty?
        prompt += "Previous messages:\n\n"
        
        messages.each do |message|
          prompt += "#{message[:role]}: #{message[:content]}\n\n"
        end
      end
      
      prompt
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

  # Graph module for creating deep agents
  module Graph
    def self.create_deep_agent(tools, instructions, model: nil, subagents: nil, state_schema: nil)
      # Create a default model if none is provided
      if model.nil?
        begin
          model = Models::Claude.new
        rescue => e
          begin
            model = Models::OpenAI.new
          rescue => e2
            # Fall back to mock model if no API keys are available
            model = Models::MockModel.new
          end
        end
      end
      
      # Add standard tools
      file_system = FileSystem.new
      state = state_schema ? state_schema.new : DeepAgentState.new
      
      # Create standard tools
      standard_tools = StandardTools.file_system_tools(file_system) + 
                      StandardTools.todo_tools(state) + [StandardTools.planning_tool]
      
      # Combine with user-provided tools
      all_tools = tools + standard_tools
      
      # Create LangGraph tools
      langgraph_tools = all_tools.map do |tool|
        LangGraphRb::Tool.new(
          name: tool.name,
          description: tool.description,
          parameters: tool.parameters,
          function: ->(args) { tool.call(**args) }
        )
      end
      
      # Create sub-agent tools if provided
      if subagents && !subagents.empty?
        subagent_registry = SubAgentRegistry.new
        
        subagents.each do |subagent|
          subagent_registry.register(subagent)
          
          # Create a tool for each subagent
          subagent_tool = LangGraphRb::Tool.new(
            name: "task_#{subagent.name}",
            description: "Use the #{subagent.name} subagent for tasks related to: #{subagent.description}",
            parameters: { task: "The task to perform" },
            function: ->(args) { subagent.invoke(args[:task]) }
          )
          
          langgraph_tools << subagent_tool
        end
      end
      
      # Create the LangGraph agent
      agent = LangGraphRb::Agent.new(
        model: model.to_langchain_model,
        tools: langgraph_tools,
        system_prompt: instructions,
        state: state
      )
      
      # Create a wrapper that maintains compatibility with our ReactAgent interface
      ReactAgentWrapper.new(agent, all_tools, instructions, model, state)
    end
    
    # Wrapper class to maintain compatibility with ReactAgent interface
    class ReactAgentWrapper
      attr_reader :tools, :instructions, :model, :state
      
      def initialize(langgraph_agent, tools, instructions, model, state)
        @langgraph_agent = langgraph_agent
        @tools = tools
        @instructions = instructions
        @model = model
        @state = state
      end
      
      def run(max_iterations = 10)
        @langgraph_agent.run(max_iterations: max_iterations)
      end
    end
  end
end
