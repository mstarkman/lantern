# lib/: infrastructure code

Everything in `lib/` is infrastructure, not domain logic, and lives under the `Lantern` namespace.

- **Path → constant:** `config/application.rb` makes `lib/` the root of `Lantern` (`Rails.autoloaders.main.push_dir(..., namespace: Lantern)`), so `lib/<area>/<name>.rb` must define `Lantern::<Area>::<Name>`. Don't add a `lib/lantern/` directory, or you'd get `Lantern::Lantern::...`.
- **Syntax:** write nested blocks, so each file reopens the namespace instead of relying on it already being loaded:

  ```ruby
  module Lantern
    module BankImport
      class CsvReader
        # ...
      end
    end
  end
  ```

- **Group by area** (e.g. `lib/bank_import/`). One class per file.
- **Code needed before Rails boots** (e.g. from ERB in `config/database.yml`) isn't autoloaded yet. `require` it explicitly by path (e.g. `<% require Rails.root.join("lib/<area>/<name>").to_s %>`).
- **Not autoloaded:** `lib/tasks` (rake tasks) and `lib/assets`. Add any new non-Ruby directory to the ignore list in `config/application.rb`.
- **Tests:** mirror the path under `test/lib/` (`lib/bank_import/csv_reader.rb` → `test/lib/bank_import/csv_reader_test.rb`).
- **After adding, moving or renaming a file here**, run `bin/rails zeitwerk:check`. It eager-loads the app the way production does and fails if a path and its constant don't match.
