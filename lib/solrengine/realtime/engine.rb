module Solrengine
  module Realtime
    class Engine < ::Rails::Engine
      isolate_namespace Solrengine::Realtime

      initializer "solrengine-realtime.assets" do |app|
        app.config.assets.paths << root.join("app/assets/javascripts")
      end
    end
  end
end
