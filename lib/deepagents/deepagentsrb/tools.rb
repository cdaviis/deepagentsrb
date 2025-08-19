module DeepAgentsRb
  module Tools
    # Tool descriptions
    WRITE_TODOS_DESCRIPTION = "Use this tool to manage and track tasks. It helps you plan and break down complex tasks."
    EDIT_DESCRIPTION = "Edit a file by replacing specific content."
    TOOL_DESCRIPTION = "Read a file from the virtual file system."
    
    # Tool class to define tools
    class Tool
      attr_reader :name, :description, :function
      
      def initialize(name, description, &block)
        @name = name
        @description = description
        @function = block
      end
      
      def call(*args, **kwargs)
        begin
          @function.call(*args, **kwargs)
        rescue ArgumentError => e
          raise ToolError.new(@name, "Invalid arguments: #{e.message}")
        rescue => e
          raise ToolError.new(@name, e.message)
        end
      end
    end
    
    # Command class to represent tool results
    class Command
      attr_reader :update
      
      def initialize(update)
        raise ArgumentError, "Update must be a hash" unless update.is_a?(Hash)
        @update = update
      end
    end
    
    # Tool message class
    class ToolMessage
      attr_reader :content, :tool_call_id
      
      def initialize(content, tool_call_id:)
        @content = content
        @tool_call_id = tool_call_id
      end
      
      def to_h
        {
          role: "tool",
          content: @content,
          tool_call_id: @tool_call_id
        }
      end
    end
    
    # Define the write_todos tool
    def self.write_todos
      Tool.new("write_todos", WRITE_TODOS_DESCRIPTION) do |todos, tool_call_id:|
        Command.new(
          update: {
            todos: todos,
            messages: [
              ToolMessage.new("Updated todo list to #{todos}", tool_call_id: tool_call_id)
            ]
          }
        )
      end
    end
    
    # Define the ls tool
    def self.ls
      Tool.new("ls", "List all files") do |state|
        state.get("files", {}).keys
      end
    end
    
    # Define the read_file tool
    def self.read_file
      Tool.new("read_file", TOOL_DESCRIPTION) do |file_path, state, offset: 0, limit: 2000|
        mock_filesystem = state.get("files", {})
        
        if !mock_filesystem.key?(file_path)
          raise FileNotFoundError.new(file_path)
        end
        
        # Get file content
        content = mock_filesystem[file_path]
        
        # Handle empty file
        if content.nil? || content.strip.empty?
          return "System reminder: File exists but has empty contents"
        end
        
        # Split content into lines
        lines = content.split("\n")
        
        # Apply line offset and limit
        start_idx = offset
        end_idx = [start_idx + limit, lines.length].min
        
        # Handle case where offset is beyond file length
        if start_idx >= lines.length
          return "Error: Line offset #{offset} exceeds file length (#{lines.length} lines)"
        end
        
        # Format output with line numbers (cat -n format)
        result_lines = []
        (start_idx...end_idx).each do |i|
          line_content = lines[i]
          
          # Truncate lines longer than 2000 characters
          if line_content.length > 2000
            line_content = line_content[0...2000]
          end
          
          # Line numbers start at 1, so add 1 to the index
          line_number = i + 1
          result_lines << "#{line_number.to_s.rjust(6)}\t#{line_content}"
        end
        
        result_lines.join("\n")
      end
    end
    
    # Define the write_file tool
    def self.write_file
      Tool.new("write_file", "Write to a file") do |file_path, content, state, tool_call_id:|
        files = state.get("files", {})
        files[file_path] = content
        
        Command.new(
          update: {
            files: files,
            messages: [
              ToolMessage.new("Updated file #{file_path}", tool_call_id: tool_call_id)
            ]
          }
        )
      end
    end
    
    # Define the edit_file tool
    def self.edit_file
      Tool.new("edit_file", EDIT_DESCRIPTION) do |file_path, old_string, new_string, state, tool_call_id:, replace_all: false|
        mock_filesystem = state.get("files", {})
        
        # Check if file exists in mock filesystem
        if !mock_filesystem.key?(file_path)
          raise FileNotFoundError.new(file_path)
          return "Error: File '#{file_path}' not found"
        end
        
        # Get current file content
        content = mock_filesystem[file_path]
        
        # Check if old_string exists in the file
        if !content.include?(old_string)
          return "Error: String not found in file: '#{old_string}'"
        end
        
        # If not replace_all, check for uniqueness
        if !replace_all
          occurrences = content.scan(old_string).length
          if occurrences > 1
            return "Error: String '#{old_string}' appears #{occurrences} times in file. Use replace_all=true to replace all instances, or provide a more specific string with surrounding context."
          elsif occurrences == 0
            return "Error: String not found in file: '#{old_string}'"
          end
        end
        
        # Perform the replacement
        if replace_all
          new_content = content.gsub(old_string, new_string)
          replacement_count = content.scan(old_string).length
          result_msg = "Successfully replaced #{replacement_count} instance(s) of the string in '#{file_path}'"
        else
          new_content = content.sub(old_string, new_string) # Replace only first occurrence
          result_msg = "Successfully replaced string in '#{file_path}'"
        end
        
        # Update the mock filesystem
        mock_filesystem[file_path] = new_content
        
        Command.new(
          update: {
            files: mock_filesystem,
            messages: [ToolMessage.new(result_msg, tool_call_id: tool_call_id)]
          }
        )
      end
    end
    
    # Get all built-in tools
    def self.built_in_tools
      [
        write_todos,
        ls,
        read_file,
        write_file,
        edit_file
      ]
    end
  end
end
