# Plot aggregated catch as scatterpies on a Pacific basemap

Aggregates catch data by location (and optionally by colour and facet
variables), then plots each location as a pie chart ("scatterpie") whose
radius is proportional to total catch and whose wedges show the
proportional breakdown of `colour_by`. A size legend is added
automatically, and the plot can optionally be faceted.

## Usage

``` r
plot_aggregated_catch(
  aggregated_data,
  colour_by = NULL,
  facet_by = NULL,
  pie_radius = NULL,
  alpha = 1,
  xlim = NULL,
  ylim = NULL,
  lim_buffer = 0.1,
  water_fill = "white"
)
```

## Arguments

- aggregated_data:

  A data frame of catch data with, at minimum, `latd`, `lond` and
  `sum_catch_mt` columns.

- colour_by:

  \<[`data-masked`](https://rlang.r-lib.org/reference/args_data_masking.html)\>
  Column used to fill and split each pie into wedges (e.g. species
  code). Set to `NULL` to omit colour splitting and plot single-colour
  pies.

- facet_by:

  \<[`data-masked`](https://rlang.r-lib.org/reference/args_data_masking.html)\>
  Optional column to facet the plot by (e.g. year, gear type). Defaults
  to `NULL` (no faceting).

- pie_radius:

  Numeric scalar; multiplier applied to pie and legend circle radii.
  Defaults to `1`.

- alpha:

  Numeric scalar; fill transparency for the pie wedges. Defaults to `1`.

- xlim:

  Numeric vector of length 2 giving longitude limits (0–360 convention).
  Defaults to `c(100, 292)`.

- ylim:

  Numeric vector of length 2 giving latitude limits. Defaults to
  `c(-62, 60)`.

- lim_buffer:

  Numeric. Buffer around the outermost data points. Defaults to `0.1`.

- water_fill:

  Character string. Fill colour of the water.

## Value

A `ggplot` object.

## Examples

``` r

agg_catch <- get_aggregated_catch(year = 2020:2023, species = c("YFT", "SKJ"))
#> Error in (function (cond) .Internal(C_tryCatchHelper(addr, 1L, cond)))(structure(list(message = c(`!` = "ODBC failed with error 00000 from \\\n             \033[32m[unixODBC][Driver Manager]\033[39m."),     trace = structure(list(call = list(pkgdown::build_site_github_pages(new_process = FALSE,         install = FALSE), build_site(pkg, preview = FALSE, install = install,         new_process = new_process, ...), build_site_local(pkg = pkg,         examples = examples, run_dont_run = run_dont_run, seed = seed,         lazy = lazy, override = override, preview = preview,         devel = devel, quiet = quiet), build_reference(pkg, lazy = lazy,         examples = examples, run_dont_run = run_dont_run, seed = seed,         override = override, preview = FALSE, devel = devel),         unwrap_purrr_error(purrr::map(topics, build_reference_topic,             pkg = pkg, lazy = lazy, examples_env = examples_env,             run_dont_run = run_dont_run)), withCallingHandlers(code,             purrr_error_indexed = function(err) {                cnd_signal(err$parent)            }), purrr::map(topics, build_reference_topic, pkg = pkg,             lazy = lazy, examples_env = examples_env, run_dont_run = run_dont_run),         map_("list", .x, .f, ..., .progress = .progress), with_indexed_errors(i = i,             names = names, error_call = .purrr_error_call, call_with_cleanup(map_impl,                 environment(), .type, .progress, n, names, i)),         withCallingHandlers(expr, error = function(cnd) {            if (i == 0L) {            }            else {                message <- c(i = "In index: {i}.")                if (!is.null(names) && !is.na(names[[i]]) &&                   names[[i]] != "") {                  name <- names[[i]]                  message <- c(message, i = "With name: {name}.")                }                else {                  name <- NULL                }                cli::cli_abort(message, location = i, name = name,                   parent = cnd, call = error_call, class = "purrr_error_indexed")            }        }), call_with_cleanup(map_impl, environment(), .type,             .progress, n, names, i), .f(.x[[i]], ...), withCallingHandlers(data_reference_topic(topic,             pkg, examples_env = examples_env, run_dont_run = run_dont_run),             error = function(err) {                cli::cli_abort("Failed to parse Rd in {.file {topic$file_in}}",                   parent = err, call = quote(build_reference()))            }), data_reference_topic(topic, pkg, examples_env = examples_env,             run_dont_run = run_dont_run), run_examples(tags$tag_examples[[1]],             env = if (is.null(examples_env)) NULL else new.env(parent = examples_env),             topic = tools::file_path_sans_ext(topic$file_in),             run_dont_run = run_dont_run), highlight_examples(code,             topic, env = env), downlit::evaluate_and_highlight(code,             fig_save = fig_save_topic, env = eval_env, output_handler = handler),         evaluate::evaluate(code, child_env(env), new_device = TRUE,             output_handler = output_handler), withRestarts(with_handlers({            for (expr in tle$exprs) {                ev <- withVisible(eval(expr, envir))                watcher$capture_plot_and_output()                watcher$print_value(ev$value, ev$visible, envir)            }            TRUE        }, handlers), eval_continue = function() TRUE, eval_stop = function() FALSE),         withRestartList(expr, restarts), withOneRestart(withRestartList(expr,             restarts[-nr]), restarts[[nr]]), doWithOneRestart(return(expr),             restart), withRestartList(expr, restarts[-nr]), withOneRestart(expr,             restarts[[1L]]), doWithOneRestart(return(expr), restart),         with_handlers({            for (expr in tle$exprs) {                ev <- withVisible(eval(expr, envir))                watcher$capture_plot_and_output()                watcher$print_value(ev$value, ev$visible, envir)            }            TRUE        }, handlers), eval(call), eval(call), withCallingHandlers(code,             message = `<fn>`, warning = `<fn>`, error = `<fn>`),         withVisible(eval(expr, envir)), eval(expr, envir), eval(expr,             envir), get_aggregated_catch(year = 2020:2023, species = c("YFT",             "SKJ")), db_query(sql_query, ...), tibble::as_tibble(DBI::dbGetQuery(conn = db_connection(...),             statement = query)), DBI::dbGetQuery(conn = db_connection(...),             statement = query), db_connection(...), DBI::dbConnect(drv = odbc::odbc(),             .connection_string = connection_string, ...), DBI::dbConnect(drv = odbc::odbc(),             .connection_string = connection_string, ...), .local(drv,             ...), OdbcConnection(dsn = dsn, ..., timezone = timezone,             timezone_out = timezone_out, encoding = encoding,             name_encoding = name_encoding, bigint = bigint, timeout = timeout,             driver = driver, server = server, database = database,             uid = uid, pwd = pwd, dbms.name = dbms.name, attributes = attributes,             interruptible = interruptible, .connection_string = .connection_string),         withCallingHandlers(ptr <- odbc_connect(connection_string,             timezone = timezone, timezone_out = timezone_out,             encoding = encoding, name_encoding = name_encoding,             bigint = bigint, timeout = timeout, r_attributes = attributes,             interruptible_execution = interruptible), error = function(cnd) {            check_quoting(args)        }), odbc_connect(connection_string, timezone = timezone,             timezone_out = timezone_out, encoding = encoding,             name_encoding = name_encoding, bigint = bigint, timeout = timeout,             r_attributes = attributes, interruptible_execution = interruptible),         `<fn>`("nanodbc/nanodbc.cpp:1187: 00000\n[unixODBC][Driver Manager]Can't open lib 'SQL Server' : file not found "),         cli::cli_abort(c(`!` = "ODBC failed with error {res$cnd_context_code} from \\\n             {.field {paste0(res$cnd_context_driver, collapse = '')}}.",             set_database_error_names(res$cnd_body), i = "From {.file {res$cnd_context_nanodbc}}."),             class = "odbc_database_error", call = call), rlang::abort(message,             ..., call = call, use_cli_format = TRUE, .frame = .frame)),         parent = c(0L, 1L, 2L, 3L, 4L, 5L, 4L, 7L, 8L, 9L, 8L,         8L, 12L, 12L, 14L, 15L, 16L, 17L, 18L, 19L, 20L, 21L,         20L, 23L, 24L, 18L, 26L, 27L, 26L, 18L, 18L, 31L, 32L,         33L, 34L, 34L, 34L, 37L, 37L, 39L, 40L, 41L, 41L, 0L,         44L, 45L), visible = c(TRUE, TRUE, TRUE, TRUE, TRUE,         TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE,         TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE,         TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE,         TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE,         TRUE, TRUE, TRUE, FALSE, FALSE), namespace = c("pkgdown",         "pkgdown", "pkgdown", "pkgdown", "pkgdown", "base", "purrr",         "purrr", "purrr", "base", "purrr", "pkgdown", "base",         "pkgdown", "pkgdown", "pkgdown", "downlit", "evaluate",         "base", "base", "base", "base", "base", "base", "base",         "evaluate", "base", "base", "base", "base", "base", "base",         "fishextract", "fishextract", "tibble", "DBI", "fishextract",         "DBI", "DBI", "odbc", "odbc", "base", "odbc", "odbc",         "cli", "rlang"), scope = c("::", "::", ":::", "::", ":::",         "::", "::", ":::", ":::", "::", ":::", "local", "::",         ":::", ":::", ":::", "::", "::", "::", "local", "local",         "local", "local", "local", "local", ":::", "::", "::",         "::", "::", "::", "::", "::", "::", "::", "::", "::",         "::", "::", "local", ":::", "::", ":::", "local", "::",         "::")), row.names = c(NA, -46L), version = 2L, class = c("rlang_trace",     "rlib_trace", "tbl", "data.frame")), parent = NULL, body = c(x = "Can't open lib 'SQL Server' : file not found ",     i = "From \033[34mnanodbc/nanodbc.cpp:1187\033[39m."), rlang = list(        inherit = TRUE), call = pkgdown::build_site_github_pages(new_process = FALSE,         install = FALSE), use_cli_format = TRUE), class = c("odbc_database_error", "rlang_error", "error", "condition"))): error in evaluating the argument 'conn' in selecting a method for function 'dbGetQuery': ! ODBC failed with error 00000 from [unixODBC][Driver Manager].
#> ✖ Can't open lib 'SQL Server' : file not found
#> ℹ From nanodbc/nanodbc.cpp:1187.
plot_aggregated_catch(agg_catch)
#> Warning: This function will soon be depreciated. It will be replaced by the more general `plot_aggregate()` function. 
#>     Which by default behaves the same as this function, but with the added ability to add an alternative colour variable (e.g., an effort column).
#> Error: object 'agg_catch' not found
plot_aggregated_catch(agg_catch, colour_by = SP_CODE, facet_by = year)
#> Warning: This function will soon be depreciated. It will be replaced by the more general `plot_aggregate()` function. 
#>     Which by default behaves the same as this function, but with the added ability to add an alternative colour variable (e.g., an effort column).
#> Error: object 'agg_catch' not found

```
