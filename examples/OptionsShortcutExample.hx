var doc = '
Example of program which uses [options] shortcut in pattern.

Usage:
  options_shortcut_example.py [options] <port>

Options:
  -h --help                show this help message and exit
  --version                show version and exit
  -n, --number N           use N as a number
  -t, --timeout TIMEOUT    set timeout TIMEOUT seconds
  --apply                  apply changes to database
  -q                       operate in quiet mode
';

function main() {
	try {
		var result = docopt.Docopt.parse( doc, Sys.args(), { version : '1.0.0.rc2' } );
		trace( result );
	} catch (e) {
		trace( e );
	}
}
