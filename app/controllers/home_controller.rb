class HomeController < ApplicationController
  include PublicSurface

  skip_before_action :authenticate_user!, only: :index

  def index
    set_page_meta(
      title: Views::Home::Landing::TITLE,
      description: Views::Home::Landing::DESCRIPTION,
      path: "/",
      structured_data: StructuredData.home(base_url: canonical_base_url, description: Views::Home::Landing::DESCRIPTION)
    )
    render Views::Home::Landing.new
  end
end
