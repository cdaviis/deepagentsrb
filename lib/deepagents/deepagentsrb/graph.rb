require_relative 'tools'
require_relative 'state'
require_relative 'sub_agent'
require_relative 'models'
require 'securerandom'

module DeepAgentsRb
  module Graph
    # Base prompt for all deep agents
    BASE_PROMPT = <<~PROMPT
      You have access to a number of standard tools

      ## `write_todos`

      You have access to the `write_todos` tools to help you manage and plan tasks. Use these tools VERY frequently to ensure that you are tracking your tasks and giving the user visibility into your progress.
      These tools are also EXTREMELY helpful for planning tasks, and for breaking down larger complex tasks into smaller steps. If you do not use this tool when planning, you may forget to do important tasks - and that is unacceptable.

      It is critical that you mark todos as completed as soon as you are done with a task. Do not batch up multiple tasks before marking them as completed.
      ## `task`

      - When doing web search, prefer to use the `task` tool in order to reduce context usage.
    PROMPT
    
    # Get the default model
    def self.get_default_model
      Models.get_default_model
    end
    
    # Create a deep agent
    def self.create_deep_agent(tools, instructions, model: nil, subagents: nil, state_schema: nil)
      # Combine instructions with base prompt
      prompt = instructions + BASE_PROMPT
      
      # Get built-in tools
      built_in_tools = Tools.built_in_tools
      
      # Set default model if not provided
      model ||= get_default_model
      
      # Set default state schema
      state_schema ||= DeepAgentState
      
      # Convert subagents to proper format if provided
      subagents = (subagents || []).map do |agent|
        if agent.is_a?(Hash)
          SubAgent.from_h(agent)
        else
          agent
        end
      end
      
      # Create task tool for delegating to sub-agents
      task_tool = SubAgentSystem.create_task_tool(
        tools + built_in_tools,
        instructions,
        subagents,
        model,
        state_schema
      )
      
      # Combine all tools
      all_tools = built_in_tools + tools + [task_tool]
      
      # Create and return the deep agent
      DeepAgent.new(model, prompt, all_tools, state_schema)
    end
  end
  
  # Deep Agent class
  class DeepAgent
    attr_reader :model, :prompt, :tools, :state_class
    
    def initialize(model, prompt, tools, state_class)
      @model = model
      @prompt = prompt
      @tools = tools
      @state_class = state_class
    end
    
    def invoke(input)
      # Create initial state
      state = @state_class.new
      
      # Add messages to state if provided
      if input[:messages]
        state.messages = input[:messages]
      end
      
      # Add files to state if provided
      if input[:files]
        state.files = input[:files]
      end
      
      # Start the agent loop
      run_agent_loop(state)
    end
    
    def run_agent_loop(state)
      # Maximum number of iterations to prevent infinite loops
      max_iterations = 10
      iterations = 0
      
      while iterations < max_iterations
        iterations += 1
        
        # Get the current messages
        messages = state.messages
        
        # Generate a response from the model
        response = @model.generate(@prompt, messages)
        
        # Parse the response for tool calls
        tool_calls = parse_tool_calls(response)
        
        if tool_calls.empty?
          # No tool calls, just add the response as an assistant message
          state.update(messages: [{ role: "assistant", content: response }])
          break
        else
          # Add the response with tool calls as an assistant message
          state.update(messages: [{ role: "assistant", content: response }])
          
          # Execute each tool call
          tool_results = []
          tool_calls.each do |tool_call|
            result = execute_tool_call(tool_call, state)
            tool_results << result
            
            # Update state with tool result if it's a Command
            if result.is_a?(Tools::Command)
              state.update(result.update)
            else
              # Add tool result as a tool message
              state.update(messages: [{ 
                role: "tool", 
                content: result.to_s,
                tool_call_id: tool_call[:id]
              }])
            end
          end
          
          # Check if we should continue the loop
          if should_continue?(response, tool_results)
            next
          else
            break
          end
        end
      end
      
      state
    end
    
    private
    
    def parse_tool_calls(response)
      # This is a simple implementation that looks for tool calls in the format:
      # ```tool_call
      # {"name": "tool_name", "arguments": {"arg1": "value1", ...}}
      # ```
      
      tool_calls = []
      tool_call_pattern = /```tool_call\s+({[\s\S]*?})\s+```/m
      
      response.scan(tool_call_pattern).each do |match|
        begin
          tool_data = JSON.parse(match[0])
          tool_calls << {
            id: SecureRandom.uuid,
            name: tool_data["name"],
            arguments: tool_data["arguments"]
          }
        rescue JSON::ParserError => e
          # Skip invalid JSON
        end
      end
      
      tool_calls
    end
    
    def execute_tool_call(tool_call, state)
      tool_name = tool_call[:name]
      arguments = tool_call[:arguments]
      tool_call_id = tool_call[:id]
      
      # Find the tool
      tool = @tools.find { |t| t.name == tool_name }
      
      if tool.nil?
        return "Error: Tool '#{tool_name}' not found"
      end
      
      # Execute the tool
      begin
        # Add state and tool_call_id to arguments
        kwargs = arguments.transform_keys(&:to_sym)
        kwargs[:state] = state
        kwargs[:tool_call_id] = tool_call_id
        
        # Call the tool
        tool.call(**kwargs)
      rescue ArgumentError => e
        "Error executing tool '#{tool_name}': #{e.message}"
      end
    end
    
    def should_continue?(response, tool_results)
      # Check if the response or any tool result indicates we should continue
      # For now, we'll just continue if any tool was executed successfully
      !tool_results.empty?
    end
  end
end
