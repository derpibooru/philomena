defmodule Philomena.Users.UserWipe do
  @moduledoc """
  Performs the asynchronous personally identifying information cleanup owned by
  the Users context.

  The public entry point accepts only a trusted persisted user ID and is called
  by `Philomena.UserWipeWorker` after an authorized Users service enqueues it.
  """

  alias Philomena.Comments
  alias Philomena.Images
  alias Philomena.Posts
  alias Philomena.Reports
  alias Philomena.SourceChanges
  alias Philomena.TagChanges
  alias Philomena.UserIps
  alias Philomena.UserFingerprints

  @wipe_ip %Postgrex.INET{address: {127, 0, 1, 1}, netmask: 32}
  @wipe_fp "ffff"

  @doc """
  Scrubs IP addresses and fingerprints from the user's contributions in
  batches and deletes their IP and fingerprint history.

  ## Examples

      iex> UserWipe.perform(user.id)
      :ok

  """
  @spec perform(integer()) :: :ok
  def perform(user_id) do
    Comments.wipe_user_attribution!(user_id, @wipe_ip, @wipe_fp)
    Images.wipe_user_attribution!(user_id, @wipe_ip, @wipe_fp)
    Posts.wipe_user_attribution!(user_id, @wipe_ip, @wipe_fp)
    Reports.wipe_user_attribution!(user_id, @wipe_ip, @wipe_fp)
    SourceChanges.wipe_user_attribution!(user_id, @wipe_ip, @wipe_fp)
    TagChanges.wipe_user_attribution!(user_id, @wipe_ip, @wipe_fp)
    UserIps.delete_for_user!(user_id)
    UserFingerprints.delete_for_user!(user_id)
  end
end
