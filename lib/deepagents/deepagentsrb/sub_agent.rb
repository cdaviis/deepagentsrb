module DeepAgentsRb
  # SubAgent class to define sub-agents
  class SubAgent
    attr_reader :name, :description, :prompt, :tools
    
    def initialize(name:, description:, prompt:, tools: nil)
      @name = name
      @description = description
      @prompt = prompt
      @tools = tools
    end
    
    def to_h
      hash = {
        name: @name,
        description: @description,
        prompt: @prompt
      }
      hash[:tools] = @tools if @tools
      hash
    end
    
    def self.from_h(hash)
      new(
        name: hash[:name],
        description: hash[:description],
        prompt: hash[:prompt],
        tools: hash[:tools]
      )
    end
  end
  
  module SubAgentSystem
    # Task description templates
    TASK_DESCRIPTION_PREFIX = "Use this tool to delegate a task to a sub-agent. Available sub-agents:\n- general-purpose: A general purpose agent with the same capabilities as the main agent\n{other_agents}"
    TASK_DESCRIPTION_SUFFIX = "\n\nThe sub-agent will have access to the same tools as you do, and will be able to use them to complete the task."
    
    # Create a task tool for delegating to sub-agents
    def self.create_task_tool(tools, instructions, subagents, model, state_class)
      # Create agents hash with general-purpose agent
      agents = {
        "general-purpose" => ReactAgent.new(model, instructions, tools, state_class)
      }
      
      # Create tools by name hash
      tools_by_name = {}
      tools.each do |tool|
        tools_by_name[tool.name] = tool
      end
      
      # Create sub-agents
      subagents.each do |agent|
        if agent.tools
          agent_tools = agent.tools.map { |t| tools_by_name[t] }
        else
          agent_tools = tools
        end
        
        agents[agent.name] = ReactAgent.new(model, agent.prompt, agent_tools, state_class)
      end
      
      # Create other agents string for task description
      other_agents_string = subagents.map do |agent|
        "- #{agent.name}: #{agent.description}"
      end
      
      # Create task tool
      Tools::Tool.new(
        "task",
        TASK_DESCRIPTION_PREFIX.gsub("{other_agents}", other_agents_string.join("\n")) + TASK_DESCRIPTION_SUFFIX
      ) do |description, subagent_type, state, tool_call_id:|
        if !agents.key?(subagent_type)
          return "Error: invoked agent of type #{subagent_type}, the only allowed types are #{agents.keys.map { |k| "`#{k}`" }}"
        end
        
        sub_agent = agents[subagent_type]
        sub_state = state.dup
        sub_state.messages = [{ role: "user", content: description }]
        
        result = sub_agent.invoke(sub_state)
        
        Tools::Command.new(
          update: {
            files: result.get("files", {}),
            messages: [
              Tools::ToolMessage.new(
                result.messages.last[:content],
                tool_call_id: tool_call_id
              )
            ]
          }
        )
      end
    end
  end
  
  # Simple React Agent implementation
  class ReactAgent
    attr_reader :model, :prompt, :tools, :state_class
    
    def initialize(model, prompt, tools, state_class)
      @model = model
      @prompt = prompt
      @tools = tools
      @state_class = state_class
    end
    
    def invoke(state)
      # In a real implementation, this would use the LLM to:
      # 1. Process the input state
      # 2. Decide which tool to use
      # 3. Call the tool
      # 4. Process the tool result
      # 5. Repeat until done
      # 6. Return the final response
      
      # For now, we'll just return a simple response
      state.update(
        messages: [{ role: "assistant", content: "I've completed the task: #{state.messages.last[:content]}" }]
      )
      
      state
    end
  end
end
