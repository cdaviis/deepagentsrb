require_relative 'errors'

module DeepAgents
  # Tool class for defining tools that can be used by the agent
  class Tool
    attr_reader :name, :description, :parameters, :function

    def initialize(name, description, parameters = [], &block)
      raise ArgumentError, "Tool name cannot be nil or empty" if name.nil? || name.empty?
      raise ArgumentError, "Tool description cannot be nil or empty" if description.nil? || description.empty?
      raise ArgumentError, "Tool function block must be provided" unless block_given?

      @name = name
      @description = description
      @parameters = parameters
      @function = block
    end

    def call(*args, **kwargs)
      begin
        @function.call(*args, **kwargs)
      rescue => e
        raise ToolError.new(@name, e.message)
      end
    end

    def to_h
      {
        name: @name,
        description: @description,
        parameters: @parameters
      }
    end
  end

  # ToolRegistry class for managing tools
  class ToolRegistry
    def initialize
      @tools = {}
    end

    def register(tool)
      raise ArgumentError, "Tool must be a Tool instance" unless tool.is_a?(Tool)
      @tools[tool.name] = tool
    end

    def get(name)
      tool = @tools[name]
      raise ToolNotFoundError.new(name) unless tool
      tool
    end

    def list
      @tools.values
    end

    def names
      @tools.keys
    end

    def to_h
      @tools.transform_values(&:to_h)
    end
  end

  # FileSystem class for managing virtual files
  class FileSystem
    def initialize(initial_files = {})
      @files = initial_files
    end

    def read(path)
      file = @files[path]
      raise FileNotFoundError.new(path) unless file
      file
    end

    def write(path, content)
      @files[path] = content
    end

    def delete(path)
      raise FileNotFoundError.new(path) unless @files.key?(path)
      @files.delete(path)
    end

    def list
      @files.keys
    end

    def exists?(path)
      @files.key?(path)
    end

    def to_h
      @files
    end
  end

  # Standard tools that can be used by the agent
  module StandardTools
    def self.file_system_tools(file_system)
      [
        Tool.new("read_file", "Read a file from the file system", ["path"]) do |path|
          file_system.read(path)
        end,
        Tool.new("write_file", "Write content to a file in the file system", ["path", "content"]) do |path, content|
          file_system.write(path, content)
          "File written to #{path}"
        end,
        Tool.new("list_files", "List all files in the file system") do
          file_system.list
        end,
        Tool.new("delete_file", "Delete a file from the file system", ["path"]) do |path|
          file_system.delete(path)
          "File deleted: #{path}"
        end
      ]
    end

    def self.todo_tools(state)
      [
        Tool.new("add_todo", "Add a new todo item", ["content"]) do |content|
          todo = Todo.new(content)
          state.todos << todo
          "Todo added: #{content}"
        end,
        Tool.new("list_todos", "List all todo items") do
          state.todos.map.with_index do |todo, index|
            "#{index + 1}. [#{todo.status}] #{todo.content}"
          end
        end,
        Tool.new("update_todo", "Update a todo item status", ["index", "status"]) do |index, status|
          index = index.to_i - 1
          if index < 0 || index >= state.todos.length
            raise ArgumentError, "Invalid todo index: #{index + 1}"
          end

          todo = state.todos[index]
          todo.status = status
          "Todo updated: #{todo.content} - #{status}"
        end
      ]
    end

    def self.planning_tool
      Tool.new("plan", "Create a plan for solving a task", ["task"]) do |task|
        "Plan for #{task}:\n1. Analyze the requirements\n2. Break down into subtasks\n3. Implement each subtask\n4. Test the solution\n5. Refine as needed"
      end
    end
  end
end
