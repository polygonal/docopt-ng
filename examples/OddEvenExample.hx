var doc = '
Usage: odd_even_example.py [-h | --help] (ODD EVEN)...

Example, try:
  odd_even_example.py 1 2 3 4

Options:
  -h, --help
';

function main() {
	try {
		var result = docopt.Docopt.parse( doc, Sys.args() );
		trace( result );
	} catch (e) {
		trace( e );
	}
}
