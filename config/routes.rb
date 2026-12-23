Rails.application.routes.draw do
  devise_for :users, controllers: {
    sessions: "users/sessions",
    registrations: "users/registrations",
    passwords: "users/passwords"
  }
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Defines the root path route ("/")
  root "home#index"

  get "robots.txt", to: "seo#robots", format: false, as: :robots
  get "sitemap.xml", to: "seo#sitemap", format: false, as: :sitemap

  get "privacy", to: "legal_pages#privacy", as: :privacy
  get "terms", to: "legal_pages#terms", as: :terms

  get "contact", to: "contact_inquiries#new", as: :contact
  post "contact", to: "contact_inquiries#create"

  %w[
    wedding-budget-planner
    wedding-guest-list-manager
    wedding-checklist
    wedding-supplier-tracker
    wedding-payment-tracker
  ].each do |slug|
    get slug, to: "feature_pages#show", defaults: { slug: slug }, as: "#{slug.underscore}_feature"
  end

  resources :rsvps, only: [ :show ], path: "rsvp", param: :slug do
    resources :guests, only: [ :edit, :update ], param: :token, module: :rsvps
    resources :group_replies, only: [ :update ], param: :token, module: :rsvps
  end

  # Cascading address dropdown data (Country -> State -> City). See
  # AddressOptionsController and Views::Shared::AddressSection.
  get "address_options", to: "address_options#index"

  resource :account_session, only: [ :show, :create, :destroy ]

  get "settings", to: "settings#show", as: :settings

  resource :profile, only: [ :edit, :update ]
  resource :profile_deletion, only: [ :new, :create ]

  resources :accounts, only: [ :edit, :update ] do
    member { post :transfer_ownership }
    resources :collaborators, only: [ :new, :create, :destroy ], module: :accounts
    resources :members, only: [ :update ], module: :accounts
  end

  resources :collaborations, only: [ :show ], param: :token do
    member { post :accept }
  end
  resources :email_subscriptions, only: [ :update ], param: :category
  resource :email_unsubscribe, only: [ :show, :create, :destroy ], path: "unsubscribe/:token"

  resources :events, only: [ :index, :new, :show, :edit, :create, :update ] do
    resources :members, only: [ :index, :create, :destroy ], module: :events
  end
  resources :guests, only: [ :index, :new, :edit, :create, :update, :destroy ] do
    collection do
      get :page
      get :group_members
      patch :reorder
    end
    resource :entourage_tags, only: [ :show, :edit, :update ], module: :guests
  end
  resource :rsvp_page, only: [ :show, :update ]
  resources :guest_groups, only: [ :new, :edit, :create, :update, :destroy ] do
    resources :guests, only: [ :index, :update ], module: :guest_groups
    resource :leader, only: [ :edit, :update ], module: :guest_groups
  end
  resources :guest_categories, only: [ :new, :edit, :create, :update, :destroy ]
  resources :entourage_tags, only: [ :new, :edit, :create, :update, :destroy ] do
    resource :color, only: [ :edit, :update ], module: :entourage_tags
  end
  get "event_venues/:role", to: "event_venues#by_role",
      as: :event_venue_role, constraints: { role: /ceremony|reception/ }
  resources :event_venues, only: [ :index, :new, :show, :edit, :create, :update, :destroy ] do
    resources :contracts, only: [ :index, :create, :destroy ], module: :event_venues
    resources :packages, only: [ :index, :create, :destroy ], module: :event_venues
    resources :payment_terms, only: [ :index, :create ]
    resources :contact_persons, only: [ :index, :create ]
  end
  resources :supplier_categories, only: [ :new, :edit, :create, :update, :destroy ]
  resources :event_suppliers, only: [ :index, :new, :show, :edit, :create, :update, :destroy ] do
    resources :contracts, only: [ :index, :create, :destroy ], module: :event_suppliers
    resources :packages, only: [ :index, :create, :destroy ], module: :event_suppliers
    resources :payment_terms, only: [ :index, :create ]
    resources :contact_persons, only: [ :index, :create ]
  end
  resources :payment_terms, only: [ :update, :destroy ] do
    resources :remittances, only: [ :create ]
  end
  resources :remittances, only: [ :update, :destroy ]
  resources :contact_persons, only: [ :update, :destroy ]
  resources :notifications, only: [ :update, :destroy ] do
    collection { post :mark_all_read }
  end
  resources :checklists, only: [ :index, :new, :show, :edit, :create, :update, :destroy ] do
    resources :checklist_groups, only: [ :new, :create ]
    resources :checklist_items, only: [ :new, :create ] do
      collection { patch :reorder }
    end
  end
  resources :checklist_groups, only: [ :edit, :update, :destroy ]
  resources :checklist_items, only: [ :edit, :update, :destroy ]
  resource :budget_plan, only: [ :show, :edit, :update ]
  resources :budget_items, only: [ :new, :edit, :create, :update, :destroy ]
  resource :financial_report, only: [ :show ]
end
