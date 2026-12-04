require "digest"

# Lets several checkouts of Lantern (git worktrees) share one local Postgres
# server without sharing databases. config/database.yml appends this suffix to
# the development and test database names.
#
# LANTERN_DB_SUFFIX wins when it is set; setting it to an empty string turns
# the suffix off. Otherwise a linked git worktree, whose .git is a file rather
# than a directory, uses its directory name. The main checkout gets no suffix.
module DatabaseSuffix
  # Postgres silently truncates names past 63 bytes. This leaves room for
  # "lantern_development_" and Rails' "-<n>" parallel-test suffix.
  MAX_LENGTH = 36
  HASH_LENGTH = 8

  def self.for(root:, env: ENV)
    raw = env.fetch("LANTERN_DB_SUFFIX") do
      File.file?(File.join(root, ".git")) ? File.basename(root) : ""
    end

    slug = raw.to_s.downcase.gsub(/[^a-z0-9]+/, "_").delete_prefix("_").delete_suffix("_")
    slug.empty? ? "" : "_#{fit(slug)}"
  end

  # Short names are used as-is so they stay readable. Long ones keep a readable
  # prefix plus a hash of the full name, so two long names that share a prefix
  # still get different databases.
  def self.fit(slug)
    return slug if slug.length <= MAX_LENGTH

    prefix = slug[0, MAX_LENGTH - HASH_LENGTH - 1].delete_suffix("_")
    "#{prefix}_#{Digest::SHA256.hexdigest(slug)[0, HASH_LENGTH]}"
  end
end
