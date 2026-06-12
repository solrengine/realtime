require "minitest/autorun"
require "solrengine/realtime"

Solrengine::Rpc.configure do |config|
  config.network = "devnet"
end
