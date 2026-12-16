# Website, included by the Makefile at the root.
#
# The catalog in $(BUILD)/catalog.scm, which Guile writes with
# site/catalog.scm, joins the metadata of the pieces with the composers
# and the collections in catalog/, and gives each composer the name that
# the website shows.  Haunt reads the catalog with site/haunt.scm and
# writes the pages into $(BUILD)/site, which replaces everything in
# $(DIST) but ftp/.  Pagefind then indexes the piece pages for the search
# page.

CATALOG := $(BUILD)/catalog.scm
COMPOSERS := catalog/schema.scm catalog/composers.scm
COLLECTIONS := catalog/collections.dat
SITE_SOURCES := $(shell find site -type f ! -name '*.mk')
# Keys of the composers of the pieces, which are their first directories
PIECE_COMPOSERS := $(sort $(foreach p,$(PIECES),$(firstword $(subst /, ,$(p)))))

$(CATALOG): site/catalog.scm $(PIECE_META) $(COMPOSERS) $(COLLECTIONS)
	@mkdir -p -- $(@D)
	$(file >$@.list,$(PIECE_META))
	guile --no-auto-compile $< '$(LILYPOND_VERSION)' $@.list >$@.tmp
	mv -- $@.tmp $@
	rm -f -- $@.list

.PHONY: catalog
catalog: $(CATALOG) ## Join the metadata of the pieces into $(CATALOG)

.PHONY: check-composers
check-composers: ## Fail if the composer of a piece has no entry in catalog/composers.scm, listing them
	@mkdir -p -- $(BUILD)
	@guile --no-auto-compile $(addprefix -l ,$(COMPOSERS)) -c \
	  '(for-each (lambda (key) (unless (composer-ref key (quote name)) (display key) (newline))) (cdr (command-line)))' \
	  $(PIECE_COMPOSERS) >$(BUILD)/unknown-composers.txt
	@build-aux/report-failures.sh $(BUILD)/unknown-composers.txt $(words $(PIECE_COMPOSERS)) \
	  'composer directories have no entry in catalog/composers.scm'

.PHONY: summary
summary: $(CATALOG) ## Print the engraved and failed pieces as Markdown
	@guile --no-auto-compile -c \
	  '(let* ((catalog (call-with-input-file "$(CATALOG)" read #:encoding "UTF-8")) (failed (assq-ref catalog (quote failed)))) (format #t "## Pieces~%~%~a engraved, ~a failed:~%~%" (assq-ref catalog (quote count)) (length failed)) (for-each (lambda (path) (format #t "- ~a~%" path)) failed))'

# HTML manual, which the website publishes at manual/.  doc/Makefile
# builds the Info manual with it, since makeinfo checks the menus only for
# Info.
MANUAL_HTML := doc/build/mutopia.html

$(MANUAL_HTML): $(wildcard doc/*.texi) doc/Makefile
	$(MAKE) --directory=doc

# The home page stands for the whole site
$(DIST)/index.html: $(CATALOG) $(SITE_SOURCES) $(MANUAL_HTML)
	rm -rf -- $(BUILD)/site
	CATALOG=$(CATALOG) OUT=$(BUILD)/site SITE_URL='$(SITE_URL)' \
	  SITE_PATH='$(SITE_PATH)' FTP_URL='$(FTP_URL)' \
	  haunt build --config=site/haunt.scm
	mkdir -p -- $(BUILD)/site/manual
	cp -- $(MANUAL_HTML) $(BUILD)/site/manual/index.html
	mkdir -p -- $(DIST)
	find $(DIST) -mindepth 1 -maxdepth 1 ! -name ftp -exec rm -rf -- {} +
	cp -r -- $(BUILD)/site/. $(DIST)/
	pagefind --site $(DIST) --glob 'piece/**/*.html' --quiet

.PHONY: site
site: $(DIST)/index.html ## Build the website into $(DIST)

.PHONY: serve
serve: site ## Serve $(DIST) on http://localhost:8000
	python3 -m http.server --directory $(DIST) 8000
