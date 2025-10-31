var doc = '
Usage:
  quick_example.py tcp <host> <port> [--timeout=<seconds>]
  quick_example.py serial <port> [--baud=9600] [--timeout=<seconds>]
  quick_example.py -h | --help | --version
';

function main() {
	try {
		var result = docopt.Docopt.parse( doc, Sys.args(), { version : '0.1.1.rc2' } );
		trace( result );
	} catch (e) {
		trace( e );
	}
}
