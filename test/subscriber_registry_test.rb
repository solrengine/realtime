require "test_helper"

class SubscriberRegistryTest < Minitest::Test
  WALLET = "9WzDXwBbmkg8ZTbNMqUxvQRAyrZzDsGYdLVL9zYtAWWM"

  def setup
    @original_subscribers = Solrengine::Realtime.subscribers.dup
    Solrengine::Realtime.subscribers.clear
  end

  def teardown
    Solrengine::Realtime.subscribers.clear
    Solrengine::Realtime.subscribers.merge!(@original_subscribers)
  end

  def test_two_subscribers_both_invoked_with_wallet_address
    received = []
    Solrengine::Realtime.subscribe(:first) { |wallet| received << [ :first, wallet ] }
    Solrengine::Realtime.subscribe(:second) { |wallet| received << [ :second, wallet ] }

    Solrengine::Realtime.dispatch(WALLET)

    assert_equal [ [ :first, WALLET ], [ :second, WALLET ] ], received
  end

  def test_legacy_assignment_still_fires
    received = []
    Solrengine::Realtime.on_account_change = ->(wallet) { received << wallet }

    Solrengine::Realtime.dispatch(WALLET)

    assert_equal [ WALLET ], received
  end

  def test_legacy_reassignment_replaces_previous_callback
    received = []
    Solrengine::Realtime.on_account_change = ->(wallet) { received << [ :old, wallet ] }
    Solrengine::Realtime.on_account_change = ->(wallet) { received << [ :new, wallet ] }

    Solrengine::Realtime.dispatch(WALLET)

    assert_equal [ [ :new, WALLET ] ], received
  end

  def test_legacy_callback_registered_under_reserved_name
    callback = ->(wallet) { }
    Solrengine::Realtime.on_account_change = callback

    assert_equal callback, Solrengine::Realtime.subscribers[Solrengine::Realtime::LEGACY_SUBSCRIBER_NAME]
    assert_equal callback, Solrengine::Realtime.on_account_change
  end

  def test_raising_subscriber_is_logged_and_does_not_stop_the_rest
    received = []
    Solrengine::Realtime.subscribe(:raising) { |_wallet| raise "boom" }
    Solrengine::Realtime.subscribe(:second) { |wallet| received << wallet }

    _out, err = capture_io do
      Solrengine::Realtime.dispatch(WALLET)
    end

    assert_equal [ WALLET ], received
    assert_match(/Subscriber :raising raised: RuntimeError: boom/, err)
  end

  def test_unsubscribe_removes_subscriber
    received = []
    Solrengine::Realtime.subscribe(:gone) { |wallet| received << wallet }
    Solrengine::Realtime.unsubscribe(:gone)

    Solrengine::Realtime.dispatch(WALLET)

    assert_empty received
    assert_empty Solrengine::Realtime.subscribers
  end

  def test_dispatch_with_zero_subscribers_is_a_noop
    assert_empty Solrengine::Realtime.subscribers

    assert_nil Solrengine::Realtime.dispatch(WALLET)
  end

  def test_subscribe_without_block_raises_argument_error
    assert_raises(ArgumentError) { Solrengine::Realtime.subscribe(:nope) }
  end
end
