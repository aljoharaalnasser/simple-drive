Rails.application.routes.draw do
  post "/v1/blobs", to: "blobs#create"
  get "/v1/blobs/*id", to: "blobs#show", format: false
end
