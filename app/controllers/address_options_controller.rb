# frozen_string_literal: true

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
