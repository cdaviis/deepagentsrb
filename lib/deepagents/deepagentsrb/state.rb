require_relative 'errors'

module DeepAgentsRb
  # Todo class for managing todos
  class Todo
    attr_accessor :content, :status
    
    def initialize(content, status = "pending")
      raise ArgumentError, "Todo content cannot be nil or empty" if content.nil? || content.empty?
      @content = content
      @status = validate_status(status)
    end
    
    def to_h
      {
        content: @content,
        status: @status
      }
    end
    
    def self.from_h(hash)
      content = hash[:content] || hash["content"]
      status = hash[:status] || hash["status"] || "pending"
      
      raise ArgumentError, "Todo hash must contain content" if content.nil?
      new(content, status)
    end
    
    private
    
    def validate_status(status)
      valid_statuses = ["pending", "in_progress", "completed"]
      status = status.to_s.downcase
      
      unless valid_statuses.include?(status)
        raise ArgumentError, "Invalid todo status: #{status}. Must be one of: #{valid_statuses.join(', ')}"
      end
      
      status
    end
  end
  
  # Deep agent state class
  class DeepAgentState
    attr_reader :todos, :files, :messages
    
    def initialize
      @todos = []
      @files = {}
      @messages = []
    end
    
    def todos=(value)
      @todos = validate_todos(value)
    end
    
    def files=(value)
      raise ArgumentError, "Files must be a hash" unless value.is_a?(Hash)
      @files = value
    end
    
    def messages=(value)
      raise ArgumentError, "Messages must be an array" unless value.is_a?(Array)
      @messages = value
    end
    
    def get(key, default = nil)
      case key.to_s
      when "todos"
        @todos
      when "files"
        @files
      when "messages"
        @messages
      else
        default
      end
    end
    
    def update(todos: nil, files: nil, messages: nil)
      begin
        if todos
          @todos = validate_todos(todos)
        end
        
        if files
          raise ArgumentError, "Files must be a hash" unless files.is_a?(Hash)
          @files.merge!(files)
        end
        
        if messages
          raise ArgumentError, "Messages must be an array" unless messages.is_a?(Array)
          @messages += messages
        end
      rescue => e
        raise StateError, "Failed to update state: #{e.message}"
      end
    end
    
    def [](key)
      get(key)
    end
    
    def []=(key, value)
      case key.to_s
      when "todos"
        self.todos = value
      when "files"
        self.files = value
      when "messages"
        self.messages = value
      else
        raise ArgumentError, "Unknown state key: #{key}"
      end
    end
    
    def to_h
      {
        todos: @todos.map(&:to_h),
        files: @files,
        messages: @messages
      }
    end
    
    private
    
    def validate_todos(todos)
      raise ArgumentError, "Todos must be an array" unless todos.is_a?(Array)
      
      todos.map do |todo|
        if todo.is_a?(Todo)
          todo
        else
          Todo.from_h(todo)
        end
      end
    end
  end
end
