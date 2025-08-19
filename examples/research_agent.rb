#!/usr/bin/env ruby
# frozen_string_literal: true

# Add the lib directory to the load path
$LOAD_PATH.unshift(File.expand_path("../lib", __dir__))

require 'deepagents'

# Load environment variables from .env file if present
begin
  require 'dotenv'
  Dotenv.load
rescue LoadError
  # dotenv gem not installed, skipping
  puts "Note: dotenv gem not installed. Using environment variables directly."
end

# Define a search tool (in a real implementation, this would use a search API)
class MockInternetSearch
  def initialize
    # Mock search results
    @results = {
      "ruby gem" => "Ruby gems are packages of code that can be downloaded and used in Ruby projects. They are distributed via RubyGems.org.",
      "anthropic claude" => "Claude is a family of AI assistants created by Anthropic. Claude excels at thoughtful dialogue and complex reasoning.",
      "deep agent" => "Deep agents are AI systems that can perform complex tasks by breaking them down into smaller steps and using tools to accomplish goals."
    }
  end
  
  def search(query)
    # Find the most relevant result
    best_match = @results.keys.max_by do |key|
      # Simple relevance scoring based on word overlap
      (query.downcase.split & key.downcase.split).size
    end
    
    # Return the result or a default message
    @results[best_match] || "No results found for '#{query}'."
  end
end

# Create a search tool using the mock internet search
search_engine = MockInternetSearch.new
search_tool = DeepAgents::Tool.new(
  "search",
  "Search the internet for information"
) do |query, state:, tool_call_id:, **kwargs|
  begin
    raise ArgumentError, "Query cannot be empty" if query.nil? || query.strip.empty?
    result = search_engine.search(query)
    DeepAgents::ToolMessage.new(
      "Search results for '#{query}':\n#{result}",
      tool_call_id: tool_call_id
    )
  rescue => e
    DeepAgents::ToolMessage.new(
      "Error searching for '#{query}': #{e.message}",
      tool_call_id: tool_call_id
    )
  end
end

# Define the agent's instructions
instructions = <<~INSTRUCTIONS
  You are a research assistant that helps users find information and write reports.
  
  When given a research topic:
  1. Break down the topic into key questions to investigate
  2. Use the search tool to find information about each question
  3. Synthesize the information into a coherent report
  4. Use the write_file tool to save your report
  
  Be thorough but concise in your research.
  Always cite your sources.
INSTRUCTIONS

# Create a research sub-agent for more focused research
sub_research_prompt = <<~SUB_PROMPT
  You are a specialized research assistant. Your job is to dive deep into specific topics and extract detailed information.
  
  When given a research task:
  1. Break it down into specific questions
  2. Search for information on each question
  3. Organize the information in a structured way
  4. Return a detailed analysis
SUB_PROMPT

research_sub_agent = DeepAgents::SubAgent.new(
  name: "research-agent",
  description: "Used to research more in depth questions",
  prompt: sub_research_prompt
)

# Create the agent with proper error handling
begin
  puts "Creating research agent..."
  
  # Try to use the real API if keys are available
  if ENV['ANTHROPIC_API_KEY']
    puts "Using Anthropic Claude API"
    model = DeepAgents.claude_model
  elsif ENV['OPENAI_API_KEY']
    puts "Using OpenAI API"
    model = DeepAgents.openai_model
  else
    # Fall back to the mock model
    puts "Warning: No API keys found. Using mock model."
    model = DeepAgents::Models::MockModel.new({
      "ruby gems" => <<~RESPONSE
        I'll research Ruby gems for you.
        
        I'll break this down into steps:
        
        ```tool_call
        {"name": "write_todos", "arguments": {"todos": [{"content": "Search for Ruby gem information", "status": "pending"}, {"content": "Synthesize findings into a report", "status": "pending"}, {"content": "Save report to a file", "status": "pending"}]}}
        ```
        
        Let me search for information about Ruby gems.
        
        ```tool_call
        {"name": "search", "arguments": {"query": "ruby gem"}}
        ```
        
        Now I'll write a report based on this information.
        
        ```tool_call
        {"name": "write_todos", "arguments": {"todos": [{"content": "Search for Ruby gem information", "status": "completed"}, {"content": "Synthesize findings into a report", "status": "in_progress"}, {"content": "Save report to a file", "status": "pending"}]}}
        ```
        
        ```tool_call
        {"name": "write_file", "arguments": {"file_path": "/ruby_gems_report.md", "content": "# Ruby Gems Report\n\nRuby gems are packages of code that can be downloaded and used in Ruby projects. They are distributed via RubyGems.org.\n\n## Key Points\n\n- Ruby gems are reusable code packages\n- They are distributed through RubyGems.org\n- They make it easy to share and use code across projects\n\n## Sources\n\n- Internet search results"}}
        ```
        
        ```tool_call
        {"name": "write_todos", "arguments": {"todos": [{"content": "Search for Ruby gem information", "status": "completed"}, {"content": "Synthesize findings into a report", "status": "completed"}, {"content": "Save report to a file", "status": "completed"}]}}
        ```
        
        I've completed the research on Ruby gems and saved a report to `/ruby_gems_report.md`. The report includes information about what Ruby gems are, how they're distributed, and their purpose in the Ruby ecosystem.
      RESPONSE
    })
  end
  
  agent = DeepAgents.create_deep_agent(
    [search_tool],
    instructions,
    model: model,
    subagents: [research_sub_agent]
  )
  
  # Run the agent with a research topic
  puts "\n🤖 Running research agent..."
  result = agent.invoke(messages: [{role: "user", content: "Please research Ruby gems and write a report."}])
  
  # Print the final state
  puts "\n📊 Final State:\n"
  puts "Messages:"
  result.messages.each do |message|
    puts "#{message[:role]}: #{message[:content].split('\n').first}..."
  end
  
  puts "\n📁 Files:"
  result.files.each do |path, content|
    puts "#{path}:\n#{content}\n"
  end
  
  puts "\n📋 Todos:"
  result.todos.each do |todo|
    puts "- [#{todo.status == 'completed' ? 'x' : ' '}] #{todo.content}"
  end
rescue DeepAgents::CredentialsError => e
  puts "\n❌ API Credential Error: #{e.message}"
  puts "Please set the appropriate API key in your environment variables."
rescue DeepAgents::ModelError => e
  puts "\n❌ Model Error: #{e.message}"
  puts "There was an issue with the LLM model."
rescue DeepAgents::Error => e
  puts "\n❌ DeepAgents Error: #{e.message}"
rescue => e
  puts "\n❌ Unexpected Error: #{e.message}"
  puts e.backtrace.join("\n")
end
