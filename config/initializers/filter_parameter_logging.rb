# Keep credentials and claim-private fields out of the logs.
Rails.application.config.filter_parameters += [
  :passw, :email, :secret, :token, :_key, :crypt, :salt, :certificate, :otp, :ssn,
  :evidence, :contact_details, :private_details
]
