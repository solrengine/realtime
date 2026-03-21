require "active_support/core_ext/module/attribute_accessors"
require "solrengine/rpc"
require_relative "realtime/version"
require_relative "realtime/account_monitor"
require_relative "realtime/engine" if defined?(Rails::Engine)

module Solrengine
  module Realtime
    mattr_accessor :on_account_change

    self.on_account_change = ->(wallet_address) {
      puts "[SolRengine] Account changed: #{wallet_address}"
    }
  end
end
