require_relative 'lib/deepagents/version'

Gem::Specification.new do |spec|
  spec.name          = "deepagents"
  spec.version       = DeepAgents::VERSION
  spec.authors       = ["Chris Davis"]
  spec.email         = ["chrisdavis179@gmail.com"]

  spec.summary       = "General purpose 'deep agent' with sub-agent spawning, todo list capabilities, and mock file system for Ruby"
  spec.description   = "Ruby implementation of deepagents - a library for creating deep agents with planning capabilities, sub-agent spawning, and a mock file system"
  spec.homepage      = "https://github.com/cdaviis/deepagents"
  spec.license       = "MIT"
  spec.required_ruby_version = ">= 2.7.0"

  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = spec.homepage
  spec.metadata["changelog_uri"] = "#{spec.homepage}/blob/main/CHANGELOG.md"

  # Specify which files should be added to the gem when it is released.
  # The `git ls-files -z` loads the files in the RubyGem that have been added into git.
  spec.files = Dir.chdir(__dir__) do
    `git ls-files -z`.split("\x0").reject do |f|
      (f == __FILE__) || f.match(%r{\A(?:(?:bin|test|spec|features)/|\.(?:git|travis|circleci)|appveyor)})
    end
  end
  spec.bindir        = "exe"
  spec.executables   = spec.files.grep(%r{\Aexe/}) { |f| File.basename(f) }
  spec.require_paths = ["lib"]

  # Dependencies
  spec.add_dependency "langchainrb", "~> 0.6"
  spec.add_dependency "langgraph_rb", "~> 0.1"
  spec.add_dependency "anthropic", "~> 0.1"

  # Development dependencies
  spec.add_development_dependency "rake", "~> 13.0"
  spec.add_development_dependency "rspec", "~> 3.0"
  spec.add_development_dependency "rubocop", "~> 1.21"
end
