package main

import "core:fmt"
import "core:bufio"
import "core:os"
import "core:strings"

import "mal:mal"

main :: proc() {
	reader: bufio.Reader
	bufio.reader_init(&reader, os.to_stream(os.stdin))

	env := mal.env_top_level_make()
	defer mal.env_destroy(env)

	loop: for {
		fmt.println("user> ")
		line, err := bufio.reader_read_string(&reader, '\n')
		#partial switch err {
		case .None:
		case .EOF: break loop
		case:
			fmt.eprintln("Readline err:", err)
			continue loop
		}
		defer delete(line)
		clean_line := strings.trim_space(line)

		output := mal.rep(clean_line, env)
		fmt.println(output)
		delete(output)
		os.flush(os.stdout)
	}
}
