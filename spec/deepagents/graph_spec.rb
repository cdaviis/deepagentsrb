RSpec.describe DeepAgents::ReactAgent do
  let(:model) { instance_double(DeepAgents::Models::BaseModel) }
  let(:tools) { [instance_double(DeepAgents::Tool, name: "test_tool")] }
  let(:state) { DeepAgents::DeepAgentState.new }
  
  describe "#initialize" do
    it "creates a react agent with tools, prompt, and model" do
      agent = DeepAgents::ReactAgent.new(
        tools: tools,
        prompt: "Test prompt",
        model: model
      )
      
      expect(agent.tools).to eq(tools)
      expect(agent.prompt).to eq("Test prompt")
      expect(agent.model).to eq(model)
    end
  end
  
  describe "#invoke" do
    let(:agent) do
      DeepAgents::ReactAgent.new(
        tools: tools,
        prompt: "Test prompt",
        model: model
      )
    end
    
    let(:messages) { [{ role: "user", content: "Hello" }] }
    
    it "generates a response using the model" do
      expect(model).to receive(:generate).with(
        prompt: "Test prompt",
        messages: messages
      ).and_return("Response without tool calls")
      
      result = agent.invoke(state: state, messages: messages)
      expect(result.messages.last[:content]).to eq("Response without tool calls")
    end
    
    it "handles tool calls in the response" do
      tool = DeepAgents::Tool.new("test_tool", "Test tool") do |arg, **kwargs|
        "Tool result: #{arg}"
      end
      
      agent = DeepAgents::ReactAgent.new(
        tools: [tool],
        prompt: "Test prompt",
        model: model
      )
      
      # First response with a tool call
      expect(model).to receive(:generate).with(
        prompt: "Test prompt",
        messages: messages
      ).and_return(<<~RESPONSE
        I'll help you with that.
        
        ```tool_call
        {"name": "test_tool", "arguments": {"arg": "test"}}
        ```
      RESPONSE
      )
      
      # Second response after tool execution
      expect(model).to receive(:generate).with(
        prompt: "Test prompt",
        messages: array_including(
          *messages,
          hash_including(role: "assistant"),
          hash_including(role: "tool", name: "test_tool")
        )
      ).and_return("Final response")
      
      result = agent.invoke(state: state, messages: messages)
      expect(result.messages.last[:content]).to eq("Final response")
    end
  end
end

RSpec.describe DeepAgents::Graph do
  describe ".create_deep_agent" do
    let(:model) { instance_double(DeepAgents::Models::BaseModel) }
    let(:tools) { [instance_double(DeepAgents::Tool, name: "test_tool")] }
    let(:prompt) { "Test prompt" }
    
    it "creates a ReactAgent with the given tools, prompt, and model" do
      expect(DeepAgents::ReactAgent).to receive(:new).with(
        tools: array_including(*tools),
        prompt: prompt,
        model: model,
        sub_agent_registry: instance_of(DeepAgents::SubAgentRegistry)
      ).and_call_original
      
      agent = DeepAgents::Graph.create_deep_agent(tools, prompt, model: model)
      expect(agent).to be_a(DeepAgents::ReactAgent)
    end
    
    it "includes standard tools" do
      expect(DeepAgents::Tools).to receive(:built_in_tools).and_return([])
      
      DeepAgents::Graph.create_deep_agent(tools, prompt, model: model)
    end
    
    it "registers sub-agents" do
      sub_agent = DeepAgents::SubAgent.new(
        name: "test-agent",
        description: "Test agent",
        prompt: "Test sub-agent prompt"
      )
      
      expect_any_instance_of(DeepAgents::SubAgentRegistry).to receive(:register).with(sub_agent)
      
      DeepAgents::Graph.create_deep_agent(tools, prompt, model: model, subagents: [sub_agent])
    end
    
    it "creates a general-purpose sub-agent" do
      expect(DeepAgents::SubAgent).to receive(:new).with(
        name: "general-purpose",
        description: anything,
        prompt: prompt,
        tools: array_including(*tools)
      ).and_call_original
      
      DeepAgents::Graph.create_deep_agent(tools, prompt, model: model)
    end
    
    it "uses a mock model if none is provided" do
      agent = DeepAgents::Graph.create_deep_agent(tools, prompt)
      expect(agent.model).to be_a(DeepAgents::Models::MockModel)
    end
  end
end
