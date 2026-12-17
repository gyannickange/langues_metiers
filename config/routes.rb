Rails.application.routes.draw do
  devise_for :users, controllers: {
    sessions: "users/sessions",
    omniauth_callbacks: "users/omniauth_callbacks"
  }

  devise_scope :user do
    post "login/request_otp", to: "users/sessions#request_otp", as: :send_otp
    post "login/verify_otp", to: "users/sessions#verify_otp", as: :verify_otp
  end

  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Defines the root path route ("/")
  root "home#index"
  get "cle", to: "home#cle"
  get "conditions-generales", to: "legal#terms", as: :terms
  get "politique-confidentialite", to: "legal#privacy", as: :privacy

  require "sidekiq/web"
  authenticate :user, ->(u) { u.admin? } do
    mount Sidekiq::Web => "/sidekiq"
  end

  resource :profile, only: [ :show, :edit, :update ]
  resource :onboarding, only: [ :show, :update ], controller: "onboarding"
  resources :careers, only: [ :index ]
  namespace :api do
    namespace :v1 do
      get "/profile", to: "profiles#show"
    end
  end

  # Diagnostics
  resources :diagnostics, only: [ :new, :show ] do
    collection do
      get  :interest,        action: :interest_start
      post :submit_interest, action: :create_from_interest
    end
    member do
      get  :interest
      post :submit_interest
      get  :disc
      post :submit_disc
      get  :skills
      post :submit_skills
      get  :validation
      post :submit_validation
      get  :pay
      post :process_payment
      get  :results
      get  :pdf_status
      get  :download_pdf
      post :feedback
    end
  end

  # Pawapay waiting screen polling
  resources :payments, only: [] do
    member do
      get :status
    end
  end

  # Mobile operator list (Stimulus fetch)
  resources :mobile_operators, only: [ :index ]

  # Webhooks — CSRF exempt, handled in controller
  post "/webhooks/stripe",  to: "webhooks/stripe#receive"
  post "/webhooks/pawapay", to: "webhooks/pawapay#receive"

  namespace :admin do
    root to: "dashboard#index"
    get "dashboard/export", to: "dashboard#export", as: :dashboard_export
    resources :users, only: [ :index, :show, :update ]
    resources :careers
    resources :user_skills, only: [ :create, :destroy ]
    resources :skills
    resources :academic_fields

    resources :diagnostics,      only: [ :index, :show ]
    resources :trajectories
    resources :assessments do
      member { patch :activate }
      resources :diagnostic_questions, only: [ :index, :create, :update, :destroy ] do
        collection { patch :reorder }
        member { get :history }
      end
    end
    resources :mobile_operators
  end

  %w[400 404 422 500].each do |status|
    match "/#{status}", to: "errors#show", via: :all, defaults: { status: status }
  end
end
