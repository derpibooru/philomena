defmodule Philomena.TotpHelpers do
  alias Philomena.Users.User

  def valid_totp_code(user) do
    user
    |> User.binary_totp_secret()
    |> NimbleTOTP.verification_code()
  end
end
