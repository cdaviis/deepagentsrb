RSpec.describe DeepAgents::Tools do
  describe ".built_in_tools" do
    it "returns an array of built-in tools" do
      tools = DeepAgents::Tools.built_in_tools
      expect(tools).to be_an(Array)
      expect(tools).not_to be_empty
      
      # Check that all items are Tool instances
      expect(tools.all? { |t| t.is_a?(DeepAgents::Tool) }).to be true
      
      # Check that we have the expected built-in tools
      tool_names = tools.map(&:name)
      expect(tool_names).to include("write_todos")
      expect(tool_names).to include("ls")
      expect(tool_names).to include("read_file")
      expect(tool_names).to include("write_file")
      expect(tool_names).to include("edit_file")
    end
  end
end

RSpec.describe DeepAgents::Tool do
  let(:state) { DeepAgents::DeepAgentState.new }
  
  describe "#initialize" do
    it "creates a tool with name, description, and handler" do
      handler = ->(state:, **args) { "result" }
      tool = DeepAgents::Tool.new("test_tool", "Test tool description", &handler)
      
      expect(tool.name).to eq("test_tool")
      expect(tool.description).to eq("Test tool description")
      expect(tool.handler).to eq(handler)
    end
  end
  
  describe "#call" do
    it "calls the handler with arguments" do
      handler = ->(state:, arg1:, **args) { "Got #{arg1}" }
      tool = DeepAgents::Tool.new("test_tool", "Test tool", &handler)
      
      result = tool.call(state: state, arg1: "value1")
      expect(result).to eq("Got value1")
    end
  end
end

RSpec.describe DeepAgents::WriteTodosTool do
  let(:state) { DeepAgents::DeepAgentState.new }
  let(:tool) { DeepAgents::WriteTodosTool.new }
  
  describe "#call" do
    it "creates new todos" do
      command = tool.call(
        state: state,
        todos: [
          { content: "Task 1", status: "pending" },
          { content: "Task 2", status: "in_progress" }
        ]
      )
      
      expect(command).to be_a(DeepAgents::Command)
      
      # Apply the command to state
      state.update(command.update)
      
      expect(state.todos.size).to eq(2)
      expect(state.todos[0].content).to eq("Task 1")
      expect(state.todos[0].status).to eq("pending")
      expect(state.todos[1].content).to eq("Task 2")
      expect(state.todos[1].status).to eq("in_progress")
    end
    
    it "updates existing todos" do
      # First add some todos
      state.update(todos: [
        DeepAgents::Todo.new("Task 1", "pending"),
        DeepAgents::Todo.new("Task 2", "pending")
      ])
      
      # Now update one of them
      command = tool.call(
        state: state,
        todos: [
          { content: "Task 1", status: "completed" },
          { content: "Task 2", status: "pending" }
        ]
      )
      
      # Apply the command to state
      state.update(command.update)
      
      expect(state.todos.size).to eq(2)
      expect(state.todos[0].content).to eq("Task 1")
      expect(state.todos[0].status).to eq("completed")
      expect(state.todos[1].content).to eq("Task 2")
      expect(state.todos[1].status).to eq("pending")
    end
  end
end

RSpec.describe DeepAgents::LsTool do
  let(:state) { DeepAgents::DeepAgentState.new }
  let(:tool) { DeepAgents::LsTool.new }
  
  describe "#call" do
    it "lists files in the virtual file system" do
      # Add some files to the state
      state.update(files: {
        "file1.txt" => "Content 1",
        "dir/file2.txt" => "Content 2",
        "dir/subdir/file3.txt" => "Content 3"
      })
      
      # List files in root directory
      result = tool.call(state: state, path: "/")
      expect(result).to include("file1.txt")
      expect(result).to include("dir/")
      expect(result).not_to include("file2.txt")
      expect(result).not_to include("file3.txt")
      
      # List files in subdirectory
      result = tool.call(state: state, path: "/dir")
      expect(result).to include("file2.txt")
      expect(result).to include("subdir/")
      expect(result).not_to include("file1.txt")
      expect(result).not_to include("file3.txt")
    end
    
    it "handles empty directories" do
      result = tool.call(state: state, path: "/")
      expect(result).to eq("No files found.")
    end
  end
end

RSpec.describe DeepAgents::ReadFileTool do
  let(:state) { DeepAgents::DeepAgentState.new }
  let(:tool) { DeepAgents::ReadFileTool.new }
  
  describe "#call" do
    it "reads a file from the virtual file system" do
      # Add a file to the state
      state.update(files: {
        "file1.txt" => "This is the content of file1.txt"
      })
      
      result = tool.call(state: state, path: "/file1.txt")
      expect(result).to eq("This is the content of file1.txt")
    end
    
    it "returns an error for non-existent files" do
      result = tool.call(state: state, path: "/nonexistent.txt")
      expect(result).to include("Error")
      expect(result).to include("not found")
    end
  end
end

RSpec.describe DeepAgents::WriteFileTool do
  let(:state) { DeepAgents::DeepAgentState.new }
  let(:tool) { DeepAgents::WriteFileTool.new }
  
  describe "#call" do
    it "writes a file to the virtual file system" do
      command = tool.call(
        state: state,
        path: "/file1.txt",
        content: "This is new content"
      )
      
      expect(command).to be_a(DeepAgents::Command)
      
      # Apply the command to state
      state.update(command.update)
      
      expect(state.files["/file1.txt"]).to eq("This is new content")
    end
    
    it "overwrites existing files" do
      # Add a file to the state
      state.update(files: {
        "/file1.txt" => "Original content"
      })
      
      command = tool.call(
        state: state,
        path: "/file1.txt",
        content: "New content"
      )
      
      # Apply the command to state
      state.update(command.update)
      
      expect(state.files["/file1.txt"]).to eq("New content")
    end
  end
end

RSpec.describe DeepAgents::EditFileTool do
  let(:state) { DeepAgents::DeepAgentState.new }
  let(:tool) { DeepAgents::EditFileTool.new }
  
  describe "#call" do
    it "edits an existing file" do
      # Add a file to the state
      state.update(files: {
        "/file1.txt" => "Line 1\nLine 2\nLine 3\n"
      })
      
      command = tool.call(
        state: state,
        path: "/file1.txt",
        changes: [
          { line: 2, content: "Modified Line 2" }
        ]
      )
      
      # Apply the command to state
      state.update(command.update)
      
      expect(state.files["/file1.txt"]).to eq("Line 1\nModified Line 2\nLine 3\n")
    end
    
    it "returns an error for non-existent files" do
      result = tool.call(
        state: state,
        path: "/nonexistent.txt",
        changes: [{ line: 1, content: "New line" }]
      )
      
      expect(result).to include("Error")
      expect(result).to include("not found")
    end
  end
end
