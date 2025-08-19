require 'spec_helper'

RSpec.describe "DeepAgents Integration" do
  describe "langchainrb integration" do
    it "converts DeepAgents models to langchain models" do
      # Test Claude model conversion
      claude_model = DeepAgents::Models::Claude.new
      langchain_claude = claude_model.to_langchain_model
      expect(langchain_claude).to be_a(Langchain::LLM::Anthropic)
      
      # Test OpenAI model conversion
      openai_model = DeepAgents::Models::OpenAI.new
      langchain_openai = openai_model.to_langchain_model
      expect(langchain_openai).to be_a(Langchain::LLM::OpenAI)
      
      # Test MockModel conversion
      mock_model = DeepAgents::Models::MockModel.new
      langchain_mock = mock_model.to_langchain_model
      expect(langchain_mock).to be_a(Langchain::LLM::Base)
    end
  end
  
  describe "langgraph_rb integration" do
    it "creates a deep agent with langgraph_rb" do
      # Create a simple tool
      tool = DeepAgents::Tool.new(
        "echo",
        "Echo back the input"
      ) { |input| input }
      
      # Create a deep agent
      agent = DeepAgents::Graph.create_deep_agent(
        [tool],
        "You are a helpful assistant",
        model: DeepAgents::Models::MockModel.new
      )
      
      # Verify the agent is a ReactAgentWrapper
      expect(agent).to be_a(DeepAgents::Graph::ReactAgentWrapper)
    end
  end
end
