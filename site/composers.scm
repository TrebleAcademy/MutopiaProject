;;; Composers of catalog/composers.scm as the JSON that site/catalog.jq
;;; reads, written to standard output: an object with the fields of each
;;; composer under its key.  site/site.mk runs it from the root of the
;;; repository as
;;;
;;;   guile --no-auto-compile site/composers.scm
;;;
;;; The fields are name, short-name, real-name, born and died, born-approx
;;; and died-approx ("circa", "uncertain", or "century"), born-alt and
;;; died-alt, living, floruit as [first, last] or [year], floruit-approx
;;; ("circa"), and undated, each left out when the entry has none.  A
;;; century is the year whose hundreds in its era are those of the
;;; century: (century 15) is 1500, and (century -2) is -199, which is
;;; 200 BCE.

(use-modules (ice-9 match)
             (json)
             (srfi srfi-1))

;; The catalog and the JSON are UTF-8 whatever the locale
(fluid-set! %default-port-encoding "UTF-8")
(set-port-encoding! (current-output-port) "UTF-8")

(primitive-load "catalog/schema.scm")
(primitive-load "catalog/composers.scm")

;; Fields of a year of birth or death, under the prefix born or died
(define (year-fields prefix year)
  (define (field suffix value)
    (cons (string-append prefix suffix) value))
  (match year
    (#f '())
    ((? exact-integer?) (list (field "" year)))
    (('circa n) (list (field "" n) (field "-approx" "circa")))
    (('uncertain n) (list (field "" n) (field "-approx" "uncertain")))
    (('century n)
     (list (field "" (if (negative? n) (- 1 (* -100 n)) (* 100 n)))
           (field "-approx" "century")))
    (('either n alt) (list (field "" n) (field "-alt" alt)))))

;; Fields of years of activity
(define (floruit-fields floruit)
  (define (years value)
    (list->vector (if (list? value) value (list value))))
  (match floruit
    (#f '())
    (('circa value)
     `(("floruit" . ,(years value)) ("floruit-approx" . "circa")))
    (value `(("floruit" . ,(years value))))))

;; Fields of an entry of the catalog
(define (entry-fields entry)
  (define (field name)
    (let ((value (assq-ref entry name)))
      (if value (list (cons (symbol->string name) value)) '())))
  (append (field 'name)
          (field 'short-name)
          (field 'real-name)
          (year-fields "born" (assq-ref entry 'born))
          (year-fields "died" (assq-ref entry 'died))
          (field 'living)
          (floruit-fields (assq-ref entry 'floruit))
          (field 'undated)))

(scm->json (map (lambda (entry)
                  (cons (symbol->string (car entry))
                        (entry-fields (cdr entry))))
                (composer-entries))
           #:unicode #t)
(newline)
