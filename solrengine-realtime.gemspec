require_relative "lib/solrengine/realtime/version"

Gem::Specification.new do |spec|
  spec.name = "solrengine-realtime"
  spec.version = Solrengine::Realtime::VERSION
  spec.authors = [ "Jose Ferrer" ]
  spec.email = [ "estoy@moviendo.me" ]

  spec.summary = "Real-time Solana account monitoring via WebSocket + Turbo Streams"
  spec.description = "Subscribes to Solana WebSocket RPC for account changes and broadcasts updates via ActionCable/Turbo Streams. Includes Idiomorph auto-refresh Stimulus controller."
  spec.homepage = "https://github.com/solrengine/realtime"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.2.0"

  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = spec.homepage

  spec.files = Dir["lib/**/*", "app/**/*", "LICENSE", "README.md"]
  spec.require_paths = [ "lib" ]

  spec.add_dependency "activesupport", ">= 7.1"
  spec.add_dependency "solrengine-rpc", "~> 0.1"
  spec.add_dependency "websocket-client-simple", "~> 0.9"
end
