# Pin npm packages by running ./bin/importmap

pin "application"
pin "turbo_stream_actions"
pin "@hotwired/turbo-rails", to: "turbo.min.js"
pin "@hotwired/stimulus", to: "stimulus.min.js"
pin "@hotwired/stimulus-loading", to: "stimulus-loading.js"
pin_all_from "app/javascript/controllers", under: "controllers"
pin "@floating-ui/dom", to: "@floating-ui--dom.js" # @1.7.6
pin "@floating-ui/core", to: "@floating-ui--core.js" # @1.7.5
pin "@floating-ui/utils", to: "@floating-ui--utils.js" # @0.2.11
pin "@floating-ui/utils/dom", to: "@floating-ui--utils--dom.js" # @0.2.11
pin "embla-carousel" # @8.6.0
pin "fuse.js" # @7.3.0
pin "maska" # @3.2.0
pin "sortablejs" # @1.15.7
pin "chart.js/auto", to: "chart.js--auto.js" # @4.6.3
