RSpec.describe DeepAgents::SubAgent do
  let(:model) { instance_double(DeepAgents::Models::BaseModel) }
  let(:tools) { [instance_double(DeepAgents::Tool, name: "test_tool")] }
  
  describe "#initialize" do
    it "creates a sub-agent with name, description, and prompt" do
      sub_agent = DeepAgents::SubAgent.new(
        name: "test-agent",
        description: "Test agent description",
        prompt: "Test prompt"
      )
      
      expect(sub_agent.name).to eq("test-agent")
      expect(sub_agent.description).to eq("Test agent description")
      expect(sub_agent.prompt).to eq("Test prompt")
      expect(sub_agent.tools).to eq([])
      expect(sub_agent.model).to be_nil
    end
    
    it "accepts tools and model" do
      sub_agent = DeepAgents::SubAgent.new(
        name: "test-agent",
        description: "Test agent description",
        prompt: "Test prompt",
        tools: tools,
        model: model
      )
      
      expect(sub_agent.tools).to eq(tools)
      expect(sub_agent.model).to eq(model)
    end
  end
  
  describe "#invoke" do
    let(:sub_agent) do
      DeepAgents::SubAgent.new(
        name: "test-agent",
        description: "Test agent description",
        prompt: "Test prompt",
        tools: tools,
        model: model
      )
    end
    
    let(:state) { DeepAgents::DeepAgentState.new }
    let(:messages) { [{ role: "user", content: "Hello" }] }
    
    it "generates a response using the model" do
      expect(model).to receive(:generate).with(
        prompt: "Test prompt",
        messages: messages
      ).and_return("Response")
      
      result = sub_agent.invoke(state: state, messages: messages)
      expect(result).to eq("Response")
    end
    
    it "uses the parent model if no model is specified" do
      parent_model = instance_double(DeepAgents::Models::BaseModel)
      sub_agent = DeepAgents::SubAgent.new(
        name: "test-agent",
        description: "Test agent description",
        prompt: "Test prompt",
        tools: tools
      )
      
      expect(parent_model).to receive(:generate).with(
        prompt: "Test prompt",
        messages: messages
      ).and_return("Response")
      
      result = sub_agent.invoke(state: state, messages: messages, parent_model: parent_model)
      expect(result).to eq("Response")
    end
  end
end

RSpec.describe DeepAgents::SubAgentRegistry do
  let(:sub_agent) do
    DeepAgents::SubAgent.new(
      name: "test-agent",
      description: "Test agent description",
      prompt: "Test prompt"
    )
  end
  
  describe "#initialize" do
    it "creates an empty registry" do
      registry = DeepAgents::SubAgentRegistry.new
      expect(registry.sub_agents).to eq({})
    end
    
    it "accepts initial sub-agents" do
      registry = DeepAgents::SubAgentRegistry.new([sub_agent])
      expect(registry.sub_agents).to eq({ "test-agent" => sub_agent })
    end
  end
  
  describe "#register" do
    let(:registry) { DeepAgents::SubAgentRegistry.new }
    
    it "registers a sub-agent" do
      registry.register(sub_agent)
      expect(registry.sub_agents).to eq({ "test-agent" => sub_agent })
    end
    
    it "raises an error for duplicate names" do
      registry.register(sub_agent)
      expect { registry.register(sub_agent) }.to raise_error(DeepAgents::SubAgentError)
    end
  end
  
  describe "#get" do
    let(:registry) { DeepAgents::SubAgentRegistry.new([sub_agent]) }
    
    it "returns a registered sub-agent" do
      expect(registry.get("test-agent")).to eq(sub_agent)
    end
    
    it "raises an error for unknown names" do
      expect { registry.get("unknown") }.to raise_error(DeepAgents::SubAgentError)
    end
  end
  
  describe "#invoke" do
    let(:registry) { DeepAgents::SubAgentRegistry.new([sub_agent]) }
    let(:state) { DeepAgents::DeepAgentState.new }
    let(:model) { instance_double(DeepAgents::Models::BaseModel) }
    let(:messages) { [{ role: "user", content: "Hello" }] }
    
    it "invokes a registered sub-agent" do
      expect(sub_agent).to receive(:invoke).with(
        state: state,
        messages: messages,
        parent_model: model
      ).and_return("Response")
      
      result = registry.invoke("test-agent", state: state, messages: messages, parent_model: model)
      expect(result).to eq("Response")
    end
    
    it "raises an error for unknown names" do
      expect {
        registry.invoke("unknown", state: state, messages: messages, parent_model: model)
      }.to raise_error(DeepAgents::SubAgentError)
    end
  end
end
