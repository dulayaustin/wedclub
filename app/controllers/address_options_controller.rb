# frozen_string_literal: true

# Feeds the cascading address dropdowns (see Views::Shared::AddressSection and
# the address-cascade Stimulus controller). Given a country code it returns that
# country's states/provinces; given a country + state code it returns the state's
# cities. Values are human-readable names; `code` (when present) is passed back up
# to drive the next level of the cascade.
class AddressOptionsController < ApplicationController
  def index
    render json: { options: options }
  end

  private

  def options
    if params[:state].present?
      AddressOptions.cities(params[:country], params[:state]).map { |name| { value: name } }
    else
      AddressOptions.states(params[:country]).map { |name, code| { value: name, code: code } }
    end
  end
end
