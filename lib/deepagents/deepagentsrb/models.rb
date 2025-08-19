module DeepAgentsRb
  module Models
    # Base model interface that all model adapters should implement
    class BaseModel
      def generate(prompt, messages)
        raise NotImplementedError, "Subclasses must implement the generate method"
      end
      
      def stream_generate(prompt, messages, &block)
        # Default implementation just calls generate and yields the result
        # Subclasses can override for true streaming
        result = generate(prompt, messages)
        yield result if block_given?
        result
      end
    end
    
    # Anthropic Claude model adapter
    class Claude < BaseModel
      def initialize(api_key: nil, model: "claude-3-sonnet-20240229", client: nil)
        require 'anthropic'
        @api_key = api_key || ENV['ANTHROPIC_API_KEY']
        @model = model
        @client = client || Anthropic::Client.new(api_key: @api_key)
      end
      
      def generate(prompt, messages)
        response = @client.messages(
          model: @model,
          max_tokens: 4096,
          messages: messages,
          system: prompt
        )
        response.content[0].text
      end
      
      def stream_generate(prompt, messages, &block)
        response = @client.messages(
          model: @model,
          max_tokens: 4096,
          messages: messages,
          system: prompt,
          stream: true
        )
        
        full_text = ""
        response.each do |chunk|
          if chunk.type == "content_block_delta" && chunk.delta.type == "text"
            full_text += chunk.delta.text
            yield chunk.delta.text if block_given?
          end
        end
        
        full_text
      end
    end
    
    # OpenAI model adapter
    class OpenAI < BaseModel
      def initialize(api_key: nil, model: "gpt-4o", client: nil)
        require 'openai'
        @api_key = api_key || ENV['OPENAI_API_KEY']
        @model = model
        @client = client || ::OpenAI::Client.new(access_token: @api_key)
      end
      
      def generate(prompt, messages)
        # Convert messages to OpenAI format if needed
        openai_messages = messages.map do |msg|
          msg = msg.transform_keys(&:to_sym) if msg.is_a?(Hash)
          msg
        end
        
        # Add system message with prompt
        openai_messages.unshift({ role: "system", content: prompt }) unless prompt.nil? || prompt.empty?
        
        response = @client.chat(
          parameters: {
            model: @model,
            messages: openai_messages
          }
        )
        
        response.dig("choices", 0, "message", "content")
      end
      
      def stream_generate(prompt, messages, &block)
        # Convert messages to OpenAI format if needed
        openai_messages = messages.map do |msg|
          msg = msg.transform_keys(&:to_sym) if msg.is_a?(Hash)
          msg
        end
        
        # Add system message with prompt
        openai_messages.unshift({ role: "system", content: prompt }) unless prompt.nil? || prompt.empty?
        
        full_text = ""
        @client.chat(
          parameters: {
            model: @model,
            messages: openai_messages,
            stream: true
          }
        ) do |chunk|
          content = chunk.dig("choices", 0, "delta", "content")
          if content
            full_text += content
            yield content if block_given?
          end
        end
        
        full_text
      end
    end
    
    # Mock model for testing
    class MockModel < BaseModel
      def initialize(responses = {})
        @responses = responses
        @default_response = "I'll help you with that task."
      end
      
      def generate(prompt, messages)
        # Try to match the last user message to a predefined response
        last_user_message = messages.reverse.find { |m| m[:role] == "user" || m["role"] == "user" }
        
        if last_user_message
          content = last_user_message[:content] || last_user_message["content"]
          
          # Check if we have a matching response
          @responses.each do |key, response|
            return response if content.include?(key)
          end
        end
        
        # Return default response if no match found
        @default_response
      end
    end
    
    # Get the default model (used when no model is specified)
    def self.get_default_model
      # Try to use Claude if the API key is available
      if ENV['ANTHROPIC_API_KEY']
        begin
          require 'anthropic'
          return Claude.new
        rescue LoadError
          # Anthropic gem not available
        end
      end
      
      # Try to use OpenAI if the API key is available
      if ENV['OPENAI_API_KEY']
        begin
          require 'openai'
          return OpenAI.new
        rescue LoadError
          # OpenAI gem not available
        end
      end
      
      # Fall back to mock model
      MockModel.new
    end
  end
end
