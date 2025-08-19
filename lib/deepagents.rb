require_relative "deepagents/version"
require_relative "deepagents/errors"
require_relative "deepagents/state"
require_relative "deepagents/tools"
require_relative "deepagents/sub_agent"
require_relative "deepagents/models"
require_relative "deepagents/graph"

# External dependencies
require "langchainrb"
require "langgraph_rb"

module DeepAgents
  # Main entry point to create a deep agent
  def self.create_deep_agent(tools, instructions, model: nil, subagents: nil, state_schema: nil)
    begin
      # Validate inputs
      raise ArgumentError, "Tools must be an array" unless tools.is_a?(Array)
      raise ArgumentError, "Instructions cannot be nil or empty" if instructions.nil? || instructions.empty?
      
      # If model is a string, try to create an appropriate model adapter
      if model.is_a?(String)
        if model.downcase.include?("claude")
          model = Models::Claude.new(model: model)
        elsif model.downcase.include?("gpt") || model.downcase.include?("openai")
          model = Models::OpenAI.new(model: model)
        else
          # Default to Claude if we can't determine the model type
          model = Models::Claude.new(model: model)
        end
      end
      
      Graph.create_deep_agent(tools, instructions, model: model, subagents: subagents, state_schema: state_schema)
    rescue => e
      # Wrap any errors in our own Error class
      raise Error, "Failed to create deep agent: #{e.message}"
    end
  end
  
  # Convenience method to create a Claude model
  def self.claude_model(api_key: nil, model: "claude-3-sonnet-20240229")
    begin
      Models::Claude.new(api_key: api_key, model: model)
    rescue LoadError => e
      raise Error, "Failed to create Claude model: The 'anthropic' gem is not installed. Please run 'gem install anthropic' or add it to your Gemfile."
    rescue => e
      raise Error, "Failed to create Claude model: #{e.message}"
    end
  end
  
  # Convenience method to create an OpenAI model
  def self.openai_model(api_key: nil, model: "gpt-4o")
    begin
      Models::OpenAI.new(api_key: api_key, model: model)
    rescue LoadError => e
      raise Error, "Failed to create OpenAI model: The 'openai' gem is not installed. Please run 'gem install openai' or add it to your Gemfile."
    rescue => e
      raise Error, "Failed to create OpenAI model: #{e.message}"
    end
  end
end
