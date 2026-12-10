# Restart the Rails server after modifying this file.

# Prevent sensitive information from appearing in application logs.
Rails.application.config.filter_parameters += [
  :passw, :email, :secret, :token, :_key,
  :crypt, :salt, :certificate, :otp, :ssn,
  :cvv, :cvc,

  :data,          # Hide uploaded Base64 data
  :authorization  # Hide authorization parameters
]
