# Showing and sharing a map

A map is an R object until something shows it. There are three ways:
served from your R session, drawn in a document, or written as a folder
that opens with no R. They show the same page, with the same side panel.

``` r

library(ogis)
positions <- og_example("trawlsurvey")
m <- og_map(positions, title = "Groundfish survey") |>
  og_point(colour = behaviour, name = "Positions")
```

## In R: print it

Printing a map serves it from your R session and opens it, in RStudio’s
Viewer or in a browser:

``` r

m
```

The page talks to R while it is open: R cuts the tiles as you pan and
zoom, and answers a click with the row. So the map lives as long as the
R session does, and only on your own computer (`127.0.0.1`).

[`og_serve()`](https://einarhjorleifsson.github.io/ogis/reference/og_serve.md)
is what printing calls, and has the settings:

``` r

og_serve(m)                 # the same as printing
og_serve(m, port = 8800)    # at an address of your choosing: http://localhost:8800
og_serve(m, open = FALSE)   # serve it, open nothing; the address is returned
og_stop()                   # stop serving
```

A map served with no `port` replaces the one served before it, so
printing map after map leaves one page, not twenty. Give two maps a
`port` each to keep both open side by side.

In a script run with `Rscript`, R ends when the script does, and the map
with it. `wait = TRUE` keeps it serving until you stop it (Ctrl-C):

``` r

og_serve(m, port = 8800, wait = TRUE)
```

## In a document: print it in a chunk

In Quarto or R Markdown, a map printed in a chunk is drawn live in the
page, as every map in these articles is. The chunk’s options set its
size:

```` markdown
```{r}
#| out-height: 400px
og_map(positions) |> og_point(colour = behaviour)
```
````

Here nothing is served: the map’s data are written beside the document,
so keep a document’s maps small (a few tens of thousands of rows) and
the page stays light. The document must keep its files beside it, as
Quarto and pkgdown do; a self-contained HTML file cannot hold a map.

## As a folder: `og_bundle()`

[`og_bundle()`](https://einarhjorleifsson.github.io/ogis/reference/og_bundle.md)
writes the map with its data into a folder. A double click on its
`index.html` opens it in a browser, on any computer, with no R and no
server; only the base map still comes from the network.

``` r

dir <- og_bundle(m, file.path(tempdir(), "survey-map"), overwrite = TRUE)
list.files(dir)
#> [1] "data"       "index.html" "vendor"
```

To share the map, share the folder: zip it and send it, put it on a
shared drive, or copy it to a web server, where it is a page like any
other. `maxzoom` trades depth of zoom for size; each zoom level less
makes the folder a good deal smaller:

``` r

og_bundle(m, "survey-map", maxzoom = 10)
```

## Which one?

|  | Printed in R | In a document | A bundle |
|----|----|----|----|
| Needs R running | yes | no | no |
| Size of data | any, millions of rows | small | what you are willing to ship |
| Who can open it | you | readers of the document | anyone with the folder |
| Notes and verdicts from readers | yes | no | no |

## Sharing a view

Whichever way the map is shown, its address holds the view: the place,
the zoom and every choice made in the side panel. The 🔗 button at the
top of the panel copies it. See [The side
panel](https://einarhjorleifsson.github.io/ogis/articles/side-panel.md).
