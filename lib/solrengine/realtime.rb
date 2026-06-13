require "active_support/core_ext/module/attribute_accessors"
require "solrengine/rpc"
require_relative "realtime/version"
require_relative "realtime/account_monitor"
require_relative "realtime/engine" if defined?(Rails::Engine)

module Solrengine
  module Realtime
    # Reserved name used by the legacy single-callback API
    # (Solrengine::Realtime.on_account_change=).
    LEGACY_SUBSCRIBER_NAME = :legacy_on_account_change

    class << self
      # Registry of account-change subscribers, keyed by name.
      def subscribers
        @subscribers ||= {}
      end

      # Register a subscriber. The block is called with the wallet address
      # whenever a monitored account changes. Registering under an existing
      # name replaces the previous subscriber.
      def subscribe(name, &block)
        raise ArgumentError, "a block is required" unless block

        subscribers[name] = block
        block
      end

      # Remove a subscriber by name. Returns the removed block, or nil.
      def unsubscribe(name)
        subscribers.delete(name)
      end

      # Dispatch an account change to all registered subscribers.
      # A subscriber raising is logged and does not prevent the remaining
      # subscribers from running. With zero subscribers this is a no-op.
      def dispatch(wallet_address)
        subscribers.dup.each do |name, block|
          block.call(wallet_address)
        rescue => e
          log_subscriber_error(name, e)
        end
        nil
      end

      # Legacy single-callback API (soft-deprecated; prefer subscribe/unsubscribe).
      # Assignment registers the callable under LEGACY_SUBSCRIBER_NAME;
      # re-assignment replaces it, preserving the 0.1 replace semantics.
      def on_account_change=(callable)
        if callable.nil?
          unsubscribe(LEGACY_SUBSCRIBER_NAME)
        else
          subscribers[LEGACY_SUBSCRIBER_NAME] = callable
        end
      end

      def on_account_change
        subscribers[LEGACY_SUBSCRIBER_NAME]
      end

      private

      def log_subscriber_error(name, error)
        message = "[Solrengine::Realtime] Subscriber #{name.inspect} raised: #{error.class}: #{error.message}"
        if defined?(Rails) && Rails.respond_to?(:logger) && Rails.logger
          Rails.logger.warn(message)
        else
          warn(message)
        end
      end
    end

    # Default subscriber, kept from 0.1; assigning on_account_change= replaces it.
    self.on_account_change = ->(wallet_address) {
      puts "[SolRengine] Account changed: #{wallet_address}"
    }
  end
end
