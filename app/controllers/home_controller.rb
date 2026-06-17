class HomeController < ApplicationController
  include PublicSurface

  skip_before_action :authenticate_user!, only: :index

  def index
    render Views::Home::Landing.new
  end
end
