Rails.application.routes.draw do
  namespace :api do
    namespace :v1 do
      get 'search', to: 'search#index'
      resources :inventory, only: [:index, :show]
    end
  end
end
