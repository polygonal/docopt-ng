var doc = '
Not a serious example.

Usage:
  calculator_example.py <value> ( ( + | - | * | / ) <value> )...
  calculator_example.py <function> <value> [( , <value> )]...
  calculator_example.py (-h | --help)

Examples:
  calculator_example.py 1 + 2 + 3 + 4 + 5
  calculator_example.py 1 + 2 * 3 / 4 - 5
  calculator_example.py sum 10 , 20 , 30 , 40

Options:
  -h, --help
';

function main() {
	try {
		var result = docopt.Docopt.parse( doc, '1 + 2 * 3 / 4 - 5' );
		trace( result );
	} catch (e) {
		trace( e );
	}
}
