defmodule PhilomenaMedia.Processors.Png do
  @moduledoc false

  alias PhilomenaMedia.Intensities
  alias PhilomenaMedia.Analyzers
  alias PhilomenaMedia.Analyzers.Result
  alias PhilomenaMedia.Remote
  alias PhilomenaMedia.Processors.Processor
  alias PhilomenaMedia.Strip
  alias PhilomenaMedia.Processors

  @behaviour Processor

  @spec versions(Processors.version_list()) :: [Processors.version_filename()]
  def versions(sizes) do
    Enum.map(sizes, fn {name, _} -> "#{name}.png" end)
  end

  @spec process(Result.t(), Path.t(), Processors.version_list()) :: Processors.edit_script()
  def process(analysis, file, versions) do
    {stripped, animated?} = strip(file, analysis.animated?)

    {:ok, intensities} = Intensities.file(stripped)

    scaled = Enum.flat_map(versions, &scale(stripped, animated?, &1))

    if stripped != file do
      [
        replace_original: stripped,
        intensities: intensities,
        thumbnails: scaled
      ]
    else
      [
        intensities: intensities,
        thumbnails: scaled
      ]
    end
  end

  @spec post_process(Result.t(), Path.t()) :: Processors.edit_script()
  def post_process(analysis, file) do
    if analysis.animated? do
      # libpng has trouble with animations, so skip optimization
      []
    else
      [replace_original: optimize(file)]
    end
  end

  @spec intensities(Result.t(), Path.t()) :: Intensities.t()
  def intensities(_analysis, file) do
    {:ok, intensities} = Intensities.file(file)
    intensities
  end

  @spec strip(Path.t(), boolean()) :: {Path.t(), boolean()}
  defp strip(file, false = animated?) do
    if Strip.requires_strip?(file) do
      {Strip.strip(file, ".png"), animated?}
    else
      {file, animated?}
    end
  end

  defp strip(file, _animated?) do
    stripped = Briefly.create!(extname: ".png")

    # Transcode animated PNG to normalize play count
    # and reduce APNG to PNG in the single-frame case
    {_output, 0} =
      Remote.cmd("ffmpeg", [
        "-loglevel",
        "0",
        "-y",
        "-i",
        file,
        "-plays",
        "0",
        "-f",
        "apng",
        stripped
      ])

    analysis = Analyzers.Png.analyze(stripped)

    if analysis.animated? do
      {stripped, true}
    else
      # If not considered animated after normalization, perform strip
      strip(stripped, false)
    end
  end

  # Sobelow misidentifies removing the .bak file
  # sobelow_skip ["Traversal.FileModule"]
  defp optimize(file) do
    optimized = Briefly.create!(extname: ".png")

    {_output, 0} =
      Remote.cmd("optipng", ["-fix", "-i0", "-o2", "-quiet", "-clobber", file, "-out", optimized])

    # Remove useless .bak file
    File.rm(optimized <> ".bak")

    optimized
  end

  defp scale(file, animated?, {thumb_name, {width, height}}) do
    scaled = Briefly.create!(extname: ".png")

    scale_filter =
      "scale=w=#{width}:h=#{height}:force_original_aspect_ratio=decrease,format=rgb32"

    {_output, 0} =
      if animated? do
        Remote.cmd("ffmpeg", [
          "-loglevel",
          "0",
          "-y",
          "-i",
          file,
          "-plays",
          "0",
          "-vf",
          scale_filter,
          "-f",
          "apng",
          scaled
        ])
      else
        Remote.cmd("ffmpeg", ["-loglevel", "0", "-y", "-i", file, "-vf", scale_filter, scaled])
      end

    Remote.cmd("optipng", ["-i0", "-o1", "-quiet", "-clobber", scaled])

    [{:copy, scaled, "#{thumb_name}.png"}]
  end
end
