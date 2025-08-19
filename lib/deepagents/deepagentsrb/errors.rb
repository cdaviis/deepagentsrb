module DeepAgentsRb
  # Base error class for all DeepAgentsRb errors
  class Error < StandardError; end
  
  # Error raised when there's an issue with the state
  class StateError < Error; end
  
  # Error raised when there's an issue with a tool
  class ToolError < Error
    attr_reader :tool_name
    
    def initialize(tool_name, message)
      @tool_name = tool_name
      super("Error in tool '#{tool_name}': #{message}")
    end
  end
  
  # Error raised when a tool is not found
  class ToolNotFoundError < ToolError
    def initialize(tool_name)
      super(tool_name, "Tool not found")
    end
  end
  
  # Error raised when there's an issue with a file operation
  class FileError < Error; end
  
  # Error raised when a file is not found
  class FileNotFoundError < FileError
    attr_reader :path
    
    def initialize(path)
      @path = path
      super("File not found: #{path}")
    end
  end
  
  # Error raised when there's an issue with a model
  class ModelError < Error; end
  
  # Error raised when there's an issue with API credentials
  class CredentialsError < ModelError
    def initialize(model_name)
      super("Missing API credentials for #{model_name}")
    end
  end
  
  # Error raised when there's an issue with a sub-agent
  class SubAgentError < Error; end
  
  # Error raised when a sub-agent is not found
  class SubAgentNotFoundError < SubAgentError
    attr_reader :agent_name
    
    def initialize(agent_name)
      @agent_name = agent_name
      super("Sub-agent not found: #{agent_name}")
    end
  end
  
  # Error raised when there's an issue with parsing a tool call
  class ToolCallParseError < Error
    attr_reader :raw_content
    
    def initialize(message, raw_content = nil)
      @raw_content = raw_content
      super(message)
    end
  end
  
  # Error raised when there's an issue with the LLM response
  class LLMResponseError < Error; end
  
  # Error raised when the maximum number of iterations is reached
  class MaxIterationsError < Error
    def initialize(iterations)
      super("Maximum number of iterations (#{iterations}) reached")
    end
  end
end
