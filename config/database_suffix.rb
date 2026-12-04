# Lets several checkouts of Lantern (git worktrees) share one local Postgres
# server without sharing databases. config/database.yml appends this suffix to
# the development and test database names.
#
# LANTERN_DB_SUFFIX wins when it is set; setting it to an empty string turns
# the suffix off. Otherwise a linked git worktree, whose .git is a file rather
# than a directory, uses its directory name. The main checkout gets no suffix.
module DatabaseSuffix
  # Postgres names max out at 63 bytes. This leaves room for
  # "lantern_development_" and Rails' "-<n>" parallel-test suffix.
  MAX_LENGTH = 36

  def self.for(root:, env: ENV)
    raw = env.fetch("LANTERN_DB_SUFFIX") do
      File.file?(File.join(root, ".git")) ? File.basename(root) : ""
    end

    slug = raw.to_s.downcase.gsub(/[^a-z0-9]+/, "_").delete_prefix("_").delete_suffix("_")[0, MAX_LENGTH]
    slug.empty? ? "" : "_#{slug}"
  end
end
