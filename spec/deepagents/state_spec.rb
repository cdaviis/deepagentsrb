RSpec.describe DeepAgents::DeepAgentState do
  describe "#initialize" do
    it "creates an empty state" do
      state = DeepAgents::DeepAgentState.new
      expect(state.todos).to eq([])
      expect(state.files).to eq({})
      expect(state.messages).to eq([])
    end
    
    it "accepts initial values" do
      todos = [DeepAgents::Todo.new("Task 1", "pending")]
      files = { "file1.txt" => "content" }
      messages = [{ role: "user", content: "Hello" }]
      
      state = DeepAgents::DeepAgentState.new(
        todos: todos,
        files: files,
        messages: messages
      )
      
      expect(state.todos).to eq(todos)
      expect(state.files).to eq(files)
      expect(state.messages).to eq(messages)
    end
  end
  
  describe "#update" do
    let(:state) { DeepAgents::DeepAgentState.new }
    
    it "updates todos" do
      todos = [DeepAgents::Todo.new("Task 1", "pending")]
      state.update(todos: todos)
      expect(state.todos).to eq(todos)
    end
    
    it "updates files" do
      files = { "file1.txt" => "content" }
      state.update(files: files)
      expect(state.files).to eq(files)
    end
    
    it "updates messages" do
      messages = [{ role: "user", content: "Hello" }]
      state.update(messages: messages)
      expect(state.messages).to eq(messages)
    end
    
    it "merges files" do
      state.update(files: { "file1.txt" => "content1" })
      state.update(files: { "file2.txt" => "content2" })
      
      expect(state.files).to eq({
        "file1.txt" => "content1",
        "file2.txt" => "content2"
      })
    end
    
    it "appends messages" do
      state.update(messages: [{ role: "user", content: "Hello" }])
      state.update(messages: [{ role: "assistant", content: "Hi" }])
      
      expect(state.messages).to eq([
        { role: "user", content: "Hello" },
        { role: "assistant", content: "Hi" }
      ])
    end
  end
  
  describe "#to_h" do
    it "returns a hash representation" do
      todos = [DeepAgents::Todo.new("Task 1", "pending")]
      files = { "file1.txt" => "content" }
      messages = [{ role: "user", content: "Hello" }]
      
      state = DeepAgents::DeepAgentState.new(
        todos: todos,
        files: files,
        messages: messages
      )
      
      hash = state.to_h
      expect(hash[:todos]).to eq(todos.map(&:to_h))
      expect(hash[:files]).to eq(files)
      expect(hash[:messages]).to eq(messages)
    end
  end
end

RSpec.describe DeepAgents::Todo do
  describe "#initialize" do
    it "creates a todo with content and status" do
      todo = DeepAgents::Todo.new("Task 1", "pending")
      expect(todo.content).to eq("Task 1")
      expect(todo.status).to eq("pending")
    end
    
    it "validates status" do
      expect { DeepAgents::Todo.new("Task", "invalid") }.to raise_error(ArgumentError)
    end
  end
  
  describe "#to_h" do
    it "returns a hash representation" do
      todo = DeepAgents::Todo.new("Task 1", "pending")
      expect(todo.to_h).to eq({
        content: "Task 1",
        status: "pending"
      })
    end
  end
  
  describe ".from_hash" do
    it "creates a todo from a hash" do
      hash = { content: "Task 1", status: "pending" }
      todo = DeepAgents::Todo.from_hash(hash)
      
      expect(todo.content).to eq("Task 1")
      expect(todo.status).to eq("pending")
    end
    
    it "handles string keys" do
      hash = { "content" => "Task 1", "status" => "pending" }
      todo = DeepAgents::Todo.from_hash(hash)
      
      expect(todo.content).to eq("Task 1")
      expect(todo.status).to eq("pending")
    end
  end
end
