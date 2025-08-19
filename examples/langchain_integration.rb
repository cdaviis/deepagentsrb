#!/usr/bin/env ruby
# frozen_string_literal: true

require "deepagents"
require "langchainrb"
require "langgraph_rb"

# Example showing integration between DeepAgents, langchainrb, and langgraph_rb

# 1. Create a langchainrb tool
search_tool = Langchain::Tool.new(
  name: "internet_search",
  description: "Search the internet for information",
  function: ->(query:) {
    puts "Searching for: #{query}"
    "Here are some results for '#{query}': [Example search results]"
  }
)

# 2. Create a DeepAgents tool
calculator_tool = DeepAgents::Tool.new(
  "calculator",
  "Perform mathematical calculations"
) do |expression|
  begin
    eval(expression).to_s
  rescue => e
    "Error: #{e.message}"
  end
end

# 3. Create a Claude model using DeepAgents
claude_model = DeepAgents.claude_model(model: "claude-3-sonnet-20240229")

# 4. Create a research sub-agent
research_agent = DeepAgents::SubAgent.new(
  name: "research-agent",
  description: "Used for in-depth research on specific topics",
  prompt: "You are a specialized research agent. Your task is to provide detailed information on specific topics."
)

# 5. Create a deep agent with both tools and the sub-agent
agent = DeepAgents.create_deep_agent(
  [calculator_tool],
  "You are a helpful assistant that can perform calculations and search for information.",
  model: claude_model,
  subagents: [research_agent]
)

# 6. Run the agent with a user query
if ARGV.length > 0
  result = agent.run(ARGV.join(" "))
  puts "Agent response:"
  puts result
else
  puts "Please provide a query as a command-line argument."
  puts "Example: ruby langchain_integration.rb 'What is 42 * 73?'"
end
