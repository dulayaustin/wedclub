# frozen_string_literal: true

module RubyUI
  module Toast
    FLASH_VARIANTS = {
      "notice" => :success,
      "alert" => :error,
      "success" => :success,
      "error" => :error,
      "warning" => :warning,
      "info" => :info
    }.freeze

    def self.flash_variant(key)
      FLASH_VARIANTS[key.to_s] || :default
    end
  end
end
