package main

import (
	"fmt"
	"net/http"
)

func main() {
	http.HandleFunc("/hoge", func(w http.ResponseWriter, r *http.Request) {
		fmt.Fprint(w, "fuga")
	})

	http.ListenAndServe(":8080", nil)
}
