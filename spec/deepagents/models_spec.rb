RSpec.describe DeepAgents::Models::BaseModel do
  describe "#generate" do
    it "raises NotImplementedError" do
      model = DeepAgents::Models::BaseModel.new
      expect { model.generate(prompt: "test", messages: []) }.to raise_error(NotImplementedError)
    end
  end
end

RSpec.describe DeepAgents::Models::MockModel do
  describe "#initialize" do
    it "creates a mock model with responses" do
      responses = { "hello" => "world" }
      model = DeepAgents::Models::MockModel.new(responses)
      expect(model.responses).to eq(responses)
    end
  end
  
  describe "#generate" do
    let(:responses) { { "hello" => "world", "test" => "response" } }
    let(:model) { DeepAgents::Models::MockModel.new(responses) }
    
    it "returns a matching response" do
      result = model.generate(prompt: "hello", messages: [])
      expect(result).to eq("world")
    end
    
    it "returns a default response for unknown inputs" do
      result = model.generate(prompt: "unknown", messages: [])
      expect(result).to include("I don't know how to respond")
    end
    
    it "uses the last user message if no prompt is provided" do
      messages = [
        { role: "user", content: "hello" }
      ]
      result = model.generate(messages: messages)
      expect(result).to eq("world")
    end
  end
end

RSpec.describe DeepAgents::Models::ClaudeModel do
  let(:client) { double("Anthropic::Client") }
  let(:model) { DeepAgents::Models::ClaudeModel.new(client) }
  
  describe "#generate" do
    it "calls the Anthropic client with correct parameters" do
      messages = [{ role: "user", content: "Hello" }]
      response = double("response", content: [double("content", text: "Hi there")])
      
      expect(client).to receive(:messages).with(
        hash_including(
          model: "claude-3-opus-20240229",
          max_tokens: 4096,
          messages: messages,
          system: anything
        )
      ).and_return(response)
      
      result = model.generate(messages: messages)
      expect(result).to eq("Hi there")
    end
    
    it "uses the provided prompt as system message" do
      prompt = "You are a helpful assistant"
      messages = [{ role: "user", content: "Hello" }]
      response = double("response", content: [double("content", text: "Hi there")])
      
      expect(client).to receive(:messages).with(
        hash_including(
          system: prompt
        )
      ).and_return(response)
      
      model.generate(prompt: prompt, messages: messages)
    end
  end
end

RSpec.describe DeepAgents::Models::OpenAIModel do
  let(:client) { double("OpenAI::Client") }
  let(:model) { DeepAgents::Models::OpenAIModel.new(client) }
  
  describe "#generate" do
    it "calls the OpenAI client with correct parameters" do
      messages = [{ role: "user", content: "Hello" }]
      response = double("response", dig: double("message", dig: "Hi there"))
      
      expect(client).to receive(:chat).with(
        parameters: hash_including(
          model: "gpt-4-turbo",
          messages: array_including(
            hash_including(role: "system"),
            *messages
          )
        )
      ).and_return(response)
      
      result = model.generate(messages: messages)
      expect(result).to eq("Hi there")
    end
    
    it "uses the provided prompt as system message" do
      prompt = "You are a helpful assistant"
      messages = [{ role: "user", content: "Hello" }]
      response = double("response", dig: double("message", dig: "Hi there"))
      
      expect(client).to receive(:chat).with(
        parameters: hash_including(
          messages: array_including(
            { role: "system", content: prompt },
            *messages
          )
        )
      ).and_return(response)
      
      model.generate(prompt: prompt, messages: messages)
    end
  end
end
