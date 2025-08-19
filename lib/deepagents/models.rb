require_relative 'errors'

module DeepAgents
  module Models
    # Base model class for LLM models
    class BaseModel
      attr_reader :model

      def initialize(model:)
        @model = model
      end

      def generate(prompt, tools = nil)
        raise NotImplementedError, "Subclasses must implement the generate method"
      end
      
      def to_langchain_model
        raise NotImplementedError, "Subclasses must implement the to_langchain_model method"
      end
    end

    # Claude model adapter
    class Claude < BaseModel
      def initialize(api_key: nil, model: "claude-3-sonnet-20240229")
        super(model: model)
        @api_key = api_key || ENV["ANTHROPIC_API_KEY"]
        
        begin
          require 'anthropic'
        rescue LoadError
          raise LoadError, "The 'anthropic' gem is required for Claude models"
        end
        
        if @api_key.nil? || @api_key.empty?
          raise CredentialsError.new("Claude")
        end
        
        @client = Anthropic::Client.new(api_key: @api_key)
      end

      def generate(prompt, tools = nil)
        begin
          messages = [{ role: "user", content: prompt }]
          
          params = {
            model: @model,
            messages: messages,
            max_tokens: 4096,
            temperature: 0.7
          }
          
          if tools && !tools.empty?
            tool_definitions = tools.map do |tool|
              {
                name: tool.name,
                description: tool.description,
                parameters: {
                  type: "object",
                  properties: Hash[tool.parameters.map { |param| [param, { type: "string" }] }],
                  required: tool.parameters
                }
              }
            end
            
            params[:tools] = tool_definitions
          end
          
          response = @client.messages.create(**params)
          
          if tools && !tools.empty? && response.content.first.type == "tool_use"
            tool_call = response.content.first.tool_use
            return {
              content: nil,
              tool_calls: [{
                name: tool_call.name,
                arguments: tool_call.parameters
              }]
            }
          else
            return {
              content: response.content.first.text,
              tool_calls: []
            }
          end
        rescue => e
          raise ModelError, "Claude API error: #{e.message}"
        end
      end
      
      def to_langchain_model
        # Create and return a langchainrb Claude model
        require 'langchain'
        Langchain::LLM::Anthropic.new(
          api_key: @api_key,
          model_name: @model
        )
      end
    end

    # OpenAI model adapter
    class OpenAI < BaseModel
      def initialize(api_key: nil, model: "gpt-4o")
        super(model: model)
        @api_key = api_key || ENV["OPENAI_API_KEY"]
        
        begin
          require 'openai'
        rescue LoadError
          raise LoadError, "The 'openai' gem is required for OpenAI models"
        end
        
        if @api_key.nil? || @api_key.empty?
          raise CredentialsError.new("OpenAI")
        end
        
        @client = ::OpenAI::Client.new(access_token: @api_key)
      end

      def generate(prompt, tools = nil)
        begin
          messages = [{ role: "user", content: prompt }]
          
          params = {
            model: @model,
            messages: messages,
            temperature: 0.7,
            max_tokens: 4096
          }
          
          if tools && !tools.empty?
            tool_definitions = tools.map do |tool|
              {
                type: "function",
                function: {
                  name: tool.name,
                  description: tool.description,
                  parameters: {
                    type: "object",
                    properties: Hash[tool.parameters.map { |param| [param, { type: "string" }] }],
                    required: tool.parameters
                  }
                }
              }
            end
            
            params[:tools] = tool_definitions
          end
          
          response = @client.chat(parameters: params)
          
          if tools && !tools.empty? && response.dig("choices", 0, "message", "tool_calls")
            tool_call = response.dig("choices", 0, "message", "tool_calls").first
            return {
              content: nil,
              tool_calls: [{
                name: tool_call["function"]["name"],
                arguments: JSON.parse(tool_call["function"]["arguments"])
              }]
            }
          else
            return {
              content: response.dig("choices", 0, "message", "content"),
              tool_calls: []
            }
          end
        rescue => e
          raise ModelError, "OpenAI API error: #{e.message}"
        end
      end
      
      def to_langchain_model
        # Create and return a langchainrb OpenAI model
        require 'langchain'
        Langchain::LLM::OpenAI.new(
          api_key: @api_key,
          model_name: @model
        )
      end
    end

    # Mock model for testing
    class MockModel < BaseModel
      def initialize(model: "mock-model")
        super(model: model)
      end

      def generate(prompt, tools = nil)
        if tools && !tools.empty? && prompt.include?("use tool")
          tool = tools.first
          return {
            content: nil,
            tool_calls: [{
              name: tool.name,
              arguments: Hash[tool.parameters.map { |param| [param, "test_value"] }]
            }]
          }
        else
          return {
            content: "This is a mock response for: #{prompt}",
            tool_calls: []
          }
        end
      end
      
      def to_langchain_model
        # Create and return a langchainrb mock model
        require 'langchain'
        Langchain::LLM::Base.new.tap do |model|
          # Override the complete method to return mock responses
          def model.complete(prompt:, **_kwargs)
            "This is a mock response from langchain for: #{prompt}"
          end
        end
      end
    end
  end
end
