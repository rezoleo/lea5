# frozen_string_literal: true

Rails.application.config.middleware.use OmniAuth::Builder do
  if Rails.env.local?
    provider :developer, {
      fields: [:first_name, :last_name, :email, :groups, :username]
    }
  end

  # Increase security using PKCE
  # https://github.com/omniauth/omniauth_openid_connect/pull/128#issuecomment-1307489483
  # https://oauth.net/2/pkce/
  provider :openid_connect, {
    name: :oidc,
    scope: [:openid, :email, :profile],
    response_type: :code,
    issuer: 'https://sso.rezoleo.fr',
    discovery: true,
    pkce: true,
    client_options: oidc_client_options
  }
end

def oidc_client_options
  if Rails.env.production?
    {
      identifier: Rails.configuration.x.sso_id,
      secret: Rails.configuration.x.sso_secret,
      redirect_uri: "https://lea5.rezoleo.fr#{AUTH_CALLBACK_PATH}"
    }
  elsif Rails.env.development?
    {
      identifier: Rails.configuration.x.sso_id,
      secret: Rails.configuration.x.sso_secret,
      redirect_uri: "http://127.0.0.1:3000#{AUTH_CALLBACK_PATH}"
    }
  end
end
