import utest.Assert.*;

import docopt.*;

import docopt.Docopt;

class TestDocoptNg implements utest.ITest {

	public function new() {}

	function testDocoptNgMoreMagicSpellcheckAndExpansion() {
		var TS = s -> new Tokens( s, DocoptExit );
		var o = [new Option( '-h' ), new Option( '-v', '--verbose' ), new Option( null, '--file', 1 )];
		same( parseArgv( TS( '' ), o ), [] );
		same( parseArgv( TS( '-h' ), o ), [new Option( '-h', null, 0, true )] );
		same( parseArgv( TS( '-V' ), o, false, true ), [new Option( '-v', '--verbose', 0, true )] );

		same( parseArgv( TS( '-h --File f.txt' ), o, false, true ), [
			new Option( '-h', null, 0, true ),
			new Option( null, '--file', 1, 'f.txt' ),
		] );
		same( parseArgv( TS( '-h --fiLe f.txt arg' ), o, false, true ), [
			new Option( '-h', null, 0, true ),
			new Option( null, '--file', 1, 'f.txt' ),
			new Argument( null, 'arg' ),
		] );
		same( parseArgv( TS( '-h -f f.txt arg arg2' ), o, false, true ), [
			new Option( '-h', null, 0, true ),
			new Option( null, '--file', 1, 'f.txt' ),
			new Argument( null, 'arg' ),
			new Argument( null, 'arg2' ),
		] );
	}

	function testDocoptNgNegativeFloat() {
		var args = docopt.Docopt.parse( 'usage: prog --negative_pi=NEGPI NEGTAU', '--negative_pi -3.14 -6.28' );
		same( args, { '--negative_pi' : '-3.14', 'NEGTAU' : '-6.28' } );
	}

	function testDocoptNgDoubledashVersion() {
		raises( function() {
			try {
				docopt.Docopt.parse( 'usage: prog', 'prog --version', { version : '1.2.3' } );
			} catch (e) {
				equals( e.message, '1.2.3' );
				throw e;
			}
		}, DocoptInfo );
	}

	function testDocoptNgDotAccessWithDash() {
		var doc = 'Usage: prog [-vqrd] [FILE]
		           prog INPUT OUTPUT
		           prog --help

		 Options:
		   -d --dash-arg  test this argument
		   -v             print status messages
		   -q             report only file names
		   -r             show all occurrences of the same error
		   --help

		 ';
		var arguments = docopt.Docopt.parse( doc, '-v -d file.py' );
		same( arguments, {
			'--dash-arg' : true,
			'-v' : true,
			'-q' : false,
			'-r' : false,
			'--help' : false,
			'FILE' : 'file.py',
			'INPUT' : null,
			'OUTPUT' : null
		} );
		isTrue( arguments.v );
		equals( arguments.FILE, 'file.py' );
		isTrue( arguments.dash_arg );
	}
}
