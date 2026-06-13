require "json"
require "logger"
require "websocket-client-simple"

module Solrengine
  module Realtime
    # Subscribes to Solana WebSocket RPC for real-time account changes.
    # When an account changes, dispatches to all registered subscribers
    # via Solrengine::Realtime.dispatch.
    class AccountMonitor
      SOLANA_ADDRESS_REGEX = /\A[1-9A-HJ-NP-Za-km-z]{32,44}\z/
      RECONNECT_DELAY = 5
      BROADCAST_DELAY = 3

      attr_reader :wallet_address

      def initialize(wallet_address)
        unless wallet_address.is_a?(String) && wallet_address.match?(SOLANA_ADDRESS_REGEX)
          raise ArgumentError, "Invalid Solana wallet address"
        end

        @wallet_address = wallet_address.freeze
        @ws_url = Solrengine::Rpc.configuration.ws_url

        unless @ws_url&.start_with?("wss://")
          logger.warn("[SolanaWS] WebSocket URL does not use wss:// (TLS) — connection is unencrypted")
        end

        @running = false
        @subscription_id = nil
        @account_changed = false
        @mutex = Mutex.new
        @cv = ConditionVariable.new
      end

      def start
        return if @running
        @running = true

        @ws_thread = Thread.new { websocket_loop }
        @broadcast_thread = Thread.new { broadcast_loop }
      end

      def stop
        @running = false
        @cv.signal
        @ws&.close rescue nil
        @ws_thread&.join(5)
        @broadcast_thread&.join(5)
        @ws_thread = nil
        @broadcast_thread = nil
      end

      def running?
        @running
      end

      def flag_changed!
        @mutex.synchronize do
          @account_changed = true
          @cv.signal
        end
      end

      def logger
        @logger ||= defined?(Rails) ? Rails.logger : Logger.new($stdout, progname: "SolanaWS")
      end

      private

      def websocket_loop
        while @running
          begin
            connect_and_listen
          rescue => e
            logger.error("[SolanaWS] Connection error: #{e.message}")
            sleep RECONNECT_DELAY if @running
          end
        end
      end

      def connect_and_listen
        @ws = WebSocket::Client::Simple.connect(@ws_url)
        ws = @ws
        monitor = self

        ws.on :open do
          monitor.logger.info("[SolanaWS] Connected for #{monitor.wallet_address} on #{Solrengine::Rpc.configuration.network}")
          ws.send({
            jsonrpc: "2.0",
            id: 1,
            method: "accountSubscribe",
            params: [
              monitor.wallet_address,
              { encoding: "jsonParsed", commitment: "confirmed" }
            ]
          }.to_json)
        end

        ws.on :message do |msg|
          begin
            parsed = JSON.parse(msg.data)
            if parsed["id"] == 1 && parsed["result"]
              monitor.instance_variable_set(:@subscription_id, parsed["result"])
              monitor.logger.info("[SolanaWS] Subscribed with ID #{parsed['result']}")
            elsif parsed["method"] == "accountNotification" &&
                  parsed.dig("params", "subscription") == monitor.instance_variable_get(:@subscription_id)
              monitor.logger.info("[SolanaWS] Account changed for #{monitor.wallet_address}")
              monitor.flag_changed!
            end
          rescue => e
            monitor.logger.error("[SolanaWS] Message parse error: #{e.message}")
          end
        end

        ws.on :error do |e|
          monitor.logger.error("[SolanaWS] Error: #{e.message}")
        end

        ws.on :close do
          monitor.logger.info("[SolanaWS] Disconnected")
        end

        sleep 1 while @running && !ws.closed?
      end

      def broadcast_loop
        while @running
          changed = @mutex.synchronize do
            @cv.wait(@mutex, 1) until @account_changed || !@running
            val = @account_changed
            @account_changed = false
            val
          end

          if changed && @running
            sleep BROADCAST_DELAY
            @mutex.synchronize { @account_changed = false }
            begin
              Solrengine::Realtime.dispatch(@wallet_address)
            rescue => e
              logger.error("[SolanaWS] Callback error: #{e.message}")
            end
          end
        end
      end
    end
  end
end
