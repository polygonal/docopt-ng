import utest.Assert.*;

import docopt.*;

import docopt.Docopt;

class TestDocopt implements utest.ITest {

	public function new() {}

	function testStrExt() {
		equals( 'v', docopt.Ext.lstrip( '--v', '-' ) );
		equals( 'v-', docopt.Ext.lstrip( '--v-', '-' ) );
		equals( '', docopt.Ext.lstrip( '-', '-' ) );

		equals( 'v', docopt.Ext.rstrip( 'v-', '-' ) );
		equals( '-v', docopt.Ext.rstrip( '-v-', '-' ) );
		equals( '--v', docopt.Ext.rstrip( '--v-', '-' ) );
		equals( '', docopt.Ext.rstrip( '-', '-' ) );
	}

	function testPatternFlat() {
		same( new Required( new OneOrMore( new Argument( 'N' ) ), new Option( '-a' ), new Argument( 'M' ) ).flat(), [
			new Argument( 'N' ),
			new Option( '-a' ),
			new Argument( 'M' )
		] );

		same(
			new Required(
				new NotRequired( new OptionsShortcut() ),
				new NotRequired( new Option( '-a', null ) )
			).flat( new OptionsShortcut() ),
			[
				new OptionsShortcut()
			]
		);
	}

	function testOption() {
		function compare(expected:Option, value:Option) {
			equals( expected.toString(), value.toString() );
		}

		compare( Option.parse( '-h' ), new Option( '-h', null ) );

		compare( Option.parse( '--help' ), new Option( null, '--help' ) );
		compare( Option.parse( '-h --help' ), new Option( '-h', '--help' ) );
		compare( Option.parse( '-h, --help' ), new Option( '-h', '--help' ) );

		compare( Option.parse( '-h TOPIC' ), new Option( '-h', null, 1 ) );
		compare( Option.parse( '--help TOPIC' ), new Option( null, '--help', 1 ) );

		compare( Option.parse( '-h TOPIC --help TOPIC' ), new Option( '-h', '--help', 1 ) );
		compare( Option.parse( '-h TOPIC, --help TOPIC' ), new Option( '-h', '--help', 1 ) );
		compare( Option.parse( '-h TOPIC, --help=TOPIC' ), new Option( '-h', '--help', 1 ) );

		compare( Option.parse( '-h  Description...' ), new Option( '-h', null ) );
		compare( Option.parse( '-h --help  Description...' ), new Option( '-h', '--help' ) );
		compare( Option.parse( '-h TOPIC  Description...' ), new Option( '-h', null, 1 ) );

		compare( Option.parse( '    -h' ), new Option( '-h', null ) );

		compare( Option.parse( '-h TOPIC  Description... [default: 2]' ), new Option( '-h', null, 1, '2' ) );

		compare( Option.parse( '-h TOPIC  Description... [default: topic-1]' ), new Option( '-h', null, 1, 'topic-1' ) );

		compare( Option.parse( '--help=TOPIC  ... [default: 3.14]' ), new Option( null, '--help', 1, '3.14' ) );

		compare( Option.parse( '-h, --help=DIR  ... [default: ./]' ), new Option( '-h', '--help', 1, './' ) );

		compare( Option.parse( '-h TOPIC  Description... [dEfAuLt: 2]' ), new Option( '-h', null, 1, '2' ) );
	}

	function testOptionName() {
		equals( new Option( '-h', null ).name, '-h' );
		equals( new Option( '-h', '--help' ).name, '--help' );
		equals( new Option( null, '--help' ).name, '--help' );
	}

	function testCommands() {
		same( Docopt.parse( 'Usage: prog add', 'add' ), { 'add' : true } );

		same( Docopt.parse( 'Usage: prog [add]', '' ), { 'add' : false } );

		same( Docopt.parse( 'Usage: prog [add]', 'add' ), { 'add' : true } );
		same( Docopt.parse( 'Usage: prog (add|rm)', 'add' ), { 'add' : true, 'rm' : false } );
		same( Docopt.parse( 'Usage: prog (add|rm)', 'rm' ), { 'add' : false, 'rm' : true } );
		same( Docopt.parse( 'Usage: prog a b', 'a b' ), { 'a' : true, 'b' : true } );

		raises( function() {
			try {
				Docopt.parse( 'Usage: prog a b', 'b a' );
			} catch (e:DocoptExit) {
				var r = ~/Warning: found unmatched \(duplicate\?\) arguments.*b.*a/;
				isTrue( r.match( e.message ) );
				same( e.collected, [] );
				same( e.left, [new Argument( null, 'b' ), new Argument( null, 'a' )] );
				throw e;
			}
		}, DocoptExit );
	}

	function testFormalUsage() {
		var doc = '
Usage: prog [-hv] ARG
       prog N M

       prog is a program.';

		var usageBody = parseDocstringSections( doc ).usageBody;
		equals( ' prog [-hv] ARG\n       prog N M\n', usageBody );
		equals( '( [-hv] ARG ) | ( N M )', formalUsage( usageBody ) );
	}

	function testParseArgv() {
		var ts = (s) -> new Tokens( s );

		var parseArgv = parseArgv;

		var o = [new Option( '-h' ), new Option( '-v', '--verbose' ), new Option( '-f', '--file', 1 )];

		same( parseArgv( ts( '' ), o ), [] );
		same( parseArgv( ts( '-h' ), o ), [new Option( '-h', null, 0, true )] );

		same( parseArgv( ts( '-h --verbose' ), o ), [new Option( '-h', null, 0, true ), new Option( '-v', '--verbose', 0, true )] );

		same( parseArgv( ts( '-h --file f.txt' ), o ), [new Option( '-h', null, 0, true ), new Option( '-f', '--file', 1, 'f.txt' )] );
		same( parseArgv( ts( '-h --file f.txt arg' ), o ), [
			new Option( '-h', null, 0, true ),
			new Option( '-f', '--file', 1, 'f.txt' ),
			new Argument( null, 'arg' )
		] );
		same( parseArgv( ts( '-h --file f.txt arg arg2' ), o ), [
			new Option( '-h', null, 0, true ),
			new Option( '-f', '--file', 1, 'f.txt' ),
			new Argument( null, 'arg' ),
			new Argument( null, 'arg2' )
		] );
		same( parseArgv( ts( '-h arg -- -v' ), o ), [
			new Option( '-h', null, 0, true ),
			new Argument( null, 'arg' ),
			new Argument( null, '--' ),
			new Argument( null, '-v' )
		] );
	}

	function testParsePattern() {
		var o = [new Option( '-h' ), new Option( '-v', '--verbose' ), new Option( '-f', '--file', 1 )];

		same( parsePattern( '[ -h ]', o ), new Required( new NotRequired( new Option( '-h' ) ) ) );

		same( parsePattern( '[ ARG ... ]', o ), new Required( new NotRequired( new OneOrMore( new Argument( 'ARG' ) ) ) ) );

		same(
			parsePattern( '[ -h | -v ]', o ),
			new Required( new NotRequired( new Either( new Option( '-h' ), new Option( '-v', '--verbose' ) ) ) )
		);

		same(
			parsePattern( '( -h | -v [ --file <f> ] )', o ),
			new Required( new Required( new Either(
				new Option( '-h' ),
				new Required( new Option( '-v', '--verbose' ), new NotRequired( new Option( '-f', '--file', 1, null ) ), ),
			) ) )
		);

		same(
			parsePattern( '(-h|-v[--file=<f>]N...)', o ),
			new Required( new Required( new Either(
				new Option( '-h' ),
				new Required(
					new Option( '-v', '--verbose' ),
					new NotRequired( new Option( '-f', '--file', 1, null ) ),
					new OneOrMore( new Argument( 'N' ) ),
				),
			) ) )
		);

		same(
			parsePattern( '(N [M | (K | L)] | O P)', [] ),
			new Required( new Required( new Either(
				new Required(
					new Argument( 'N' ),
					new NotRequired( new Either(
						new Argument( 'M' ),
						new Required( new Either( new Argument( 'K' ), new Argument( 'L' ) ) ),
					) ),
				),
				new Required( new Argument( 'O' ), new Argument( 'P' ) ),
			) ) )
		);

		same(
			parsePattern( '[ -h ] [N]', o ),
			new Required( new NotRequired( new Option( '-h' ) ), new NotRequired( new Argument( 'N' ) ) )
		);

		same( parsePattern( '[options]', o ), new Required( new NotRequired( new OptionsShortcut() ) ) );

		same( parsePattern( '[options] A', o ), new Required( new NotRequired( new OptionsShortcut() ), new Argument( 'A' ) ) );
		same(
			parsePattern( '-v [options]', o ),
			new Required( new Option( '-v', '--verbose' ), new NotRequired( new OptionsShortcut() ) )
		);
		same( parsePattern( 'ADD', o ), new Required( new Argument( 'ADD' ) ) );
		same( parsePattern( '<add>', o ), new Required( new Argument( '<add>' ) ) );
		same( parsePattern( 'add', o ), new Required( new Command( 'add' ) ) );
	}

	function testOptionMatch() {
		same( new Option( '-a' ).match( [new Option( '-a', true )] ), [true, [], [new Option( '-a', true )]] );
		same( new Option( '-a' ).match( [new Option( '-x' )] ), [false, [new Option( '-x' )], []] );
		same( new Option( '-a' ).match( [new Argument( 'N' )] ), [false, [new Argument( 'N' )], []] );

		same( new Option( '-a' ).match( [new Option( '-x' ), new Option( '-a' ), new Argument( 'N' )] ), [
			true,
			[
				new Option( '-x' ),
				new Argument( 'N' )
			],
			[
				new Option( '-a' )
			],
		] );

		same( new Option( '-a' ).match( [new Option( '-a', true ), new Option( '-a' )] ), [
			true,
			[new Option( '-a' )],
			[
				new Option( '-a', true )
			],
		] );
	}

	function testArgumentMatch() {
		same( new Argument( 'N' ).match( [new Argument( null, 9 )] ), [true, [], [new Argument( 'N', 9 )]] );
		same( new Argument( 'N' ).match( [new Option( '-x' )] ), [false, [new Option( '-x' )], []] );

		same( new Argument( 'N' ).match( [new Option( '-x' ), new Option( '-a' ), new Argument( null, 5 )] ), [
			true,
			[
				new Option( '-x' ),
				new Option( '-a' )
			],
			[
				new Argument( 'N', 5 )
			],
		] );

		same( new Argument( 'N' ).match( [new Argument( null, 9 ), new Argument( null, 0 )] ), [
			true,
			[new Argument( null, 0 )],
			[
				new Argument( 'N', 9 )
			],
		] );
	}

	function testCommandMatch() {
		same( new Command( 'c' ).match( [new Argument( null, 'c' )] ), [true, [], [new Command( 'c', true )],] );

		same( new Command( 'c' ).match( [new Option( '-x' )] ), [false, [new Option( '-x' )], []] );

		same( new Command( 'c' ).match( [new Option( '-x' ), new Option( '-a' ), new Argument( null, 'c' )] ), [
			true,
			[
				new Option( '-x' ),
				new Option( '-a' )
			],
			[
				new Command( 'c', true )
			],
		] );

		same( new Either( new Command( 'add', false ), new Command( 'rm', false ) ).match( [new Argument( null, 'rm' )] ), [
			true,
			[],
			[
				new Command( 'rm', true )
			]
		] );
	}

	function testOptionalMatch() {
		same( new NotRequired( new Option( '-a' ) ).match( [new Option( '-a' )] ), [true, [], [new Option( '-a' )]] );

		same( new NotRequired( new Option( '-a' ) ).match( [] ), [true, [], []] );

		same( new NotRequired( new Option( '-a' ) ).match( [new Option( '-x' )] ), [true, [new Option( '-x' )], []] );

		same( new NotRequired( new Option( '-a' ), new Option( '-b' ) ).match( [new Option( '-a' )] ), [true, [], [new Option( '-a' )]] );

		same( new NotRequired( new Option( '-a' ), new Option( '-b' ) ).match( [new Option( '-b' )] ), [true, [], [new Option( '-b' )]] );

		same( new NotRequired( new Option( '-a' ), new Option( '-b' ) ).match( [new Option( '-x' )] ), [true, [new Option( '-x' )], [],] );

		same( new NotRequired( new Argument( 'N' ) ).match( [new Argument( null, 9 )] ), [true, [], [new Argument( 'N', 9 )]] );

		same( new NotRequired( new Option( '-a' ), new Option( '-b' ) ).match( [
			new Option( '-b' ),
			new Option( '-x' ),
			new Option( '-a' )
		] ), [
			true,
			[
				new Option( '-x' )
			],
			[
				new Option( '-a' ),
				new Option( '-b' )
			]
		] );
	}

	function testRequiredMatch() {
		same( new Required( new Option( '-a' ) ).match( [new Option( '-a' )] ), [true, [], [new Option( '-a' )]] );
		same( new Required( new Option( '-a' ) ).match( [] ), [false, [], []] );

		same( new Required( new Option( '-a' ) ).match( [new Option( '-x' )] ), [false, [new Option( '-x' )], []] );
		same( new Required( new Option( '-a' ), new Option( '-b' ) ).match( [new Option( '-a' )] ), [false, [new Option( '-a' )], []] );
	}

	function testEitherMatch() {
		same( new Either( new Option( '-a' ), new Option( '-b' ) ).match( [new Option( '-a' )] ), [true, [], [new Option( '-a' )]] );

		same( new Either( new Option( '-a' ), new Option( '-b' ) ).match( [new Option( '-a' ), new Option( '-b' )] ), [
			true,
			[
				new Option( '-b' )
			],
			[
				new Option( '-a' )
			],
		] );

		same( new Either( new Option( '-a' ), new Option( '-b' ) ).match( [new Option( '-x' )] ), [false, [new Option( '-x' )], [],] );

		same( new Either( new Option( '-a' ), new Option( '-b' ), new Option( '-c' ) ).match( [new Option( '-x' ), new Option( '-b' )] ), [
			true,
			[
				new Option( '-x' )
			],
			[
				new Option( '-b' )
			]
		] );

		same( new Either( new Argument( 'M' ), new Required( new Argument( 'N' ), new Argument( 'M' ) ) ).match( [
			new Argument( null, 1 ),
			new Argument( null, 2 )
		] ), [
			true,
			[],
			[
				new Argument( 'N', 1 ),
				new Argument( 'M', 2 )
			],
		] );
	}

	function testOneOrMoreMatch() {
		same( new OneOrMore( new Argument( 'N' ) ).match( [new Argument( null, 9 )] ), [true, [], [new Argument( 'N', 9 )]] );

		same( new OneOrMore( new Argument( 'N' ) ).match( [] ), [false, [], []] );

		same( new OneOrMore( new Argument( 'N' ) ).match( [new Option( '-x' )] ), [false, [new Option( '-x' )], [],] );

		same( new OneOrMore( new Argument( 'N' ) ).match( [new Argument( null, 9 ), new Argument( null, 8 )] ), [
			true,
			[],
			[
				new Argument( 'N', 9 ),
				new Argument( 'N', 8 )
			],
		] );

		same( new OneOrMore( new Argument( 'N' ) ).match( [new Argument( null, 9 ), new Option( '-x' ), new Argument( null, 8 )] ), [
			true,
			[
				new Option( '-x' )
			],
			[
				new Argument( 'N', 9 ),
				new Argument( 'N', 8 )
			]
		] );

		same( new OneOrMore( new Option( '-a' ) ).match( [new Option( '-a' ), new Argument( null, 8 ), new Option( '-a' )] ), [
			true,
			[
				new Argument( null, 8 )
			],
			[
				new Option( '-a' ),
				new Option( '-a' )
			]
		] );

		same( new OneOrMore( new Option( '-a' ) ).match( [new Argument( null, 8 ), new Option( '-x' )] ), [
			false,
			[
				new Argument( null, 8 ),
				new Option( '-x' )
			],
			[],
		] );

		same( new OneOrMore( new Required( new Option( '-a' ), new Argument( 'N' ) ) ).match( [
			new Option( '-a' ),
			new Argument( null, 1 ),
			new Option( '-x' ),
			new Option( '-a' ),
			new Argument( null, 2 ),
		] ), [
			true,
			[
				new Option( '-x' )
			],
			[
				new Option( '-a' ),
				new Argument( 'N', 1 ),
				new Option( '-a' ),
				new Argument( 'N', 2 )
			],
		] );

		same( new OneOrMore( new NotRequired( new Argument( 'N' ) ) ).match( [new Argument( null, 9 )] ), [
			true,
			[],
			[
				new Argument( 'N', 9 )
			],
		] );
	}

	function testListArgumentMatch() {
		same( new Required( new Argument( 'N' ), new Argument( 'N' ) ).fix().match( [
			new Argument( null, '1' ),
			new Argument( null, '2' )
		] ), [
			true,
			[],
			[
				new Argument( 'N', ['1', '2'] )
			]
		] );

		same( new OneOrMore( new Argument( 'N' ) ).fix().match( [
			new Argument( null, '1' ),
			new Argument( null, '2' ),
			new Argument( null, '3' )
		] ), [
			true,
			[],
			[
				new Argument( 'N', ['1', '2', '3'] )
			]
		] );

		same( new Required( new Argument( 'N' ), new OneOrMore( new Argument( 'N' ) ) ).fix().match( [
			new Argument( null, '1' ),
			new Argument( null, '2' ),
			new Argument( null, '3' )
		] ), [
			true,
			[],
			[
				new Argument( 'N', ['1', '2', '3'] )
			],
		] );

		same( new Required( new Argument( 'N' ), new Required( new Argument( 'N' ) ) ).fix().match( [
			new Argument( null, '1' ),
			new Argument( null, '2' )
		] ), [
			true,
			[],
			[
				new Argument( 'N', ['1', '2'] )
			]
		] );
	}

	function testBasicPatternMatching() {
		// ( -a N [ -x Z ] )
		var pattern = new Required( new Option( '-a' ), new Argument( 'N' ), new NotRequired( new Option( '-x' ), new Argument( 'Z' ) ) );
		// -a N
		same( pattern.match( [new Option( '-a' ), new Argument( null, 9 )] ), [true, [], [new Option( '-a' ), new Argument( 'N', 9 )],] );

		// -a -x N Z
		same( pattern.match( [new Option( '-a' ), new Option( '-x' ), new Argument( null, 9 ), new Argument( null, 5 )] ), [
			true,
			[],
			[
				new Option( '-a' ),
				new Argument( 'N', 9 ),
				new Option( '-x' ),
				new Argument( 'Z', 5 )
			],
		] );

		// -x N Z  # BZZ!
		same( pattern.match( [new Option( '-x' ), new Argument( null, 9 ), new Argument( null, 5 )] ), [
			false,
			[
				new Option( '-x' ),
				new Argument( null, 9 ),
				new Argument( null, 5 )
			],
			[],
		] );
	}

	function testPatternEither() {
		same( transform( new Option( '-a' ) ), new Either( new Required( new Option( '-a' ) ) ) );
		same( transform( new Argument( 'A' ) ), new Either( new Required( new Argument( 'A' ) ) ) );

		same(
			transform( new Required( new Either( new Option( '-a' ), new Option( '-b' ) ), new Option( '-c' ) ) ),
			new Either( new Required( new Option( '-a' ), new Option( '-c' ) ), new Required( new Option( '-b' ), new Option( '-c' ) ) )
		);
		same(
			transform( new NotRequired( new Option( '-a' ), new Either( new Option( '-b' ), new Option( '-c' ) ) ) ),
			new Either( new Required( new Option( '-b' ), new Option( '-a' ) ), new Required( new Option( '-c' ), new Option( '-a' ) ) )
		);
		same(
			transform( new Either( new Option( '-x' ), new Either( new Option( '-y' ), new Option( '-z' ) ) ) ),
			new Either( new Required( new Option( '-x' ) ), new Required( new Option( '-y' ) ), new Required( new Option( '-z' ) ) )
		);
		same(
			transform( new OneOrMore( new Argument( 'N' ), new Argument( 'M' ) ) ),
			new Either( new Required( new Argument( 'N' ), new Argument( 'M' ), new Argument( 'N' ), new Argument( 'M' ) ) )
		);
	}

	function testPatternFixRepeatingArguments() {
		same( new Required( new Option( '-a' ) ).fixRepeatingArguments(), new Required( new Option( '-a' ) ) );

		same( new Required( new Argument( 'N', null ) ).fixRepeatingArguments(), new Required( new Argument( 'N', null ) ) );
		same(
			new Required( new Argument( 'N' ), new Argument( 'N' ) ).fixRepeatingArguments(),
			new Required( new Argument( 'N', [] ), new Argument( 'N', [] ) )
		);

		same(
			new Either( new Argument( 'N' ), new OneOrMore( new Argument( 'N' ) ) ).fix(),
			new Either( new Argument( 'N', [] ), new OneOrMore( new Argument( 'N', [] ) ) )
		);
	}

	function testSet() {
		isTrue( new Argument( 'N' ).equals( new Argument( 'N' ) ) );
		isTrue( new HashSet( new Argument( 'N' ), new Argument( 'N' ) ).equals( new HashSet( new Argument( 'N' ) ) ) );
	}

	function testPatternFixIdentities1() {
		var pattern = new Required( new Argument( 'N' ), new Argument( 'N' ) );
		equals( pattern.children[0].hash(), pattern.children[1].hash() );
		isTrue( pattern.children[0] != pattern.children[1] );
		pattern.fixIdentities();
		isTrue( pattern.children[0] == pattern.children[1] );
	}

	function testPatternFixIdentities2() {
		var pattern = new Required( new NotRequired( new Argument( 'X' ), new Argument( 'N' ) ), new Argument( 'N' ) );
		equals( pattern.children[0].children[1].hash(), pattern.children[1].hash() );
		isTrue( pattern.children[0].children[1] != pattern.children[1] );
		pattern.fixIdentities();
		isTrue( pattern.children[0].children[1] == pattern.children[1] );
	}

	function testParseLongerRejectsInappropriateToken() {
		raises( function() {
			try {
				parseLonger( new Tokens( [] ), null );
			} catch (e) {
				isTrue( e.message.indexOf( 'parseLonger got what appears to be an invalid token' ) != -1 );
				throw e;
			}
		}, haxe.Exception );

		raises( function() {
			try {
				parseLonger( new Tokens( ['not_a_long_option'] ), null );
			} catch (e) {
				isTrue( e.message.indexOf( 'parseLonger got what appears to be an invalid token' ) != -1 );
				throw e;
			}
		}, haxe.Exception );
	}

	function testParseLongerRejectsDuplicateLongOptions() {
		raises( function() {
			try {
				var options = [new Option( null, '--foo' ), new Option( null, '--foo' )];
				parseLonger( new Tokens( '--foo' ), options );
			} catch (e) {
				isTrue( e.message.indexOf( 'foo is not a unique prefix' ) != -1 );
				throw e;
			}
		}, DocoptLanguageError );
	}

	function testParseShortsRejectsInappropriateToken() {
		raises( function() {
			try {
				parseShorts( new Tokens( [] ), [] );
			} catch (e) {
				isTrue( e.message.indexOf( 'parseShorts got what appears to be an invalid token' ) != -1 );
				throw e;
			}
		}, haxe.Exception );

		raises( function() {
			try {
				parseShorts( new Tokens( ['not_a_short_option'] ), [] );
			} catch (e) {
				isTrue( e.message.indexOf( 'parseShorts got what appears to be an invalid token' ) != -1 );
				throw e;
			}
		}, haxe.Exception );
	}

	function testParseShortsRejectsDuplicateShortOptions() {
		raises( function() {
			try {
				var options = [new Option( '-f' ), new Option( '-f' )];
				parseShorts( new Tokens( '-f' ), options );
			} catch (e) {
				isTrue( e.message.indexOf( '-f is specified ambiguously 2 times' ) != -1 );
				throw e;
			}
		}, DocoptLanguageError );
	}

	function testLongOptionsErrorHandling() {
		raises( function() {
			try {
				Docopt.parse( 'Usage: prog', '--non-existent' );
			} catch (e) {
				isTrue( ~/Warning: found unmatched \(duplicate\?\) arguments.*--non-existent/.match( e.message ) );
				same( (cast e : DocoptExit).collected, [] );
				same( (cast e : DocoptExit).left, [new Option( null, '--non-existent', 0, true )] );
				throw e;
			}
		}, DocoptExit );

		raises( function() {
			try {
				Docopt.parse( 'Usage: prog [--version --verbose]\nOptions: --version\n --verbose', '--ver' );
			} catch (e) {
				isTrue( ~/Warning: found unmatched \(duplicate\?\) arguments.*--ver\b/.match( e.message ) );
				same( (cast e : DocoptExit).collected, [] );
				same( (cast e : DocoptExit).left, [new Option( null, '--ver', 0, true )] );
				throw e;
			}
		}, DocoptExit );

		raises( function() {
			try {
				Docopt.parse( 'Usage: prog --long\nOptions: --long ARG' );
			} catch (e) {
				isTrue( e.message.indexOf( 'unmatched "("' ) != -1 );
				throw e;
			}
		}, DocoptLanguageError );

		raises( function() {
			try {
				Docopt.parse( 'Usage: prog --long ARG\nOptions: --long ARG', '--long' );
			} catch (e) {
				isTrue( e.message.indexOf( '--long requires argument' ) != -1 );
				same( (cast e : DocoptExit).collected, [] );
				same( (cast e : DocoptExit).left, [] );
				throw e;
			}
		}, DocoptExit );

		raises( function() {
			try {
				Docopt.parse( 'Usage: prog --long=ARG\nOptions: --long' );
			} catch (e) {
				isTrue( e.message.indexOf( '--long must not have an argument' ) != -1 );
				throw e;
			}
		}, DocoptLanguageError );

		raises( function() {
			try {
				Docopt.parse( 'Usage: prog --long\nOptions: --long', '--long=ARG' );
			} catch (e) {
				isTrue( e.message.indexOf( '--long must not have an argument' ) != -1 );
				same( (cast e : DocoptExit).collected, [] );
				same( (cast e : DocoptExit).left, [] );
				throw e;
			}
		}, DocoptExit );
	}

	function testShortOptionsErrorHandling() {
		raises( function() {
			try {
				Docopt.parse( 'Usage: prog -x\nOptions: -x  this\n -x  that' );
			} catch (e) {
				isTrue( e.message.indexOf( '-x is specified ambiguously 2 times' ) != -1 );
				throw e;
			}
		}, DocoptLanguageError );

		raises( function() {
			try {
				Docopt.parse( 'Usage: prog', '-x' );
			} catch (e) {
				isTrue( ~/Warning: found unmatched \(duplicate\?\) arguments.*-x/.match( e.message ) );
				same( (cast e : DocoptExit).collected, [] );
				same( (cast e : DocoptExit).left, [new Option( '-x', null, 0, true )] );
				throw e;
			}
		}, DocoptExit );

		raises( function() {
			Docopt.parse( 'Usage: prog -o\n Options: -o ARG' );
		}, DocoptLanguageError );

		raises( function() {
			try {
				Docopt.parse( 'Usage: prog -o ARG\nOptions: -o ARG', '-o' );
			} catch (e) {
				isTrue( e.message.indexOf( '-o requires argument' ) != -1 );
				same( (cast e : DocoptExit).collected, [] );
				same( (cast e : DocoptExit).left, [] );
				throw e;
			}
		}, DocoptExit );
	}

	function testMatchingParen() {
		raises( function() {
			try {
				Docopt.parse( 'Usage: prog [a [b]' );
			} catch (e) {
				isTrue( e.message.indexOf( 'unmatched "["' ) != -1 );
				throw e;
			}
		}, DocoptLanguageError );

		raises( function() {
			try {
				Docopt.parse( 'Usage: prog [a [b] ] c )' );
			} catch (e) {
				isTrue( e.message.indexOf( 'unexpected ending: ")"' ) != -1 );
				throw e;
			}
		}, DocoptLanguageError );
	}

	function testAllowDoubleDash() {
		same( Docopt.parse( 'usage: prog [-o] [--] <arg>\nkptions: -o', '-- -o' ), {
			'-o' : false,
			'<arg>' : '-o',
			'--' : true,
		} );

		same( Docopt.parse( 'usage: prog [-o] [--] <arg>\nkptions: -o', '-o 1' ), {
			'-o' : true,
			'<arg>' : '1',
			'--' : false,
		} );

		raises( function() {
			try {
				Docopt.parse( 'usage: prog [-o] <arg>\noptions:-o', '-- -o' );
			} catch (e) {
				isTrue( ~/Warning: found unmatched \(duplicate\?\) arguments.*-o\b/.match( e.message ) );
				same( (cast e : DocoptExit).collected, [new Argument( '<arg>', '--' )] );
				same( (cast e : DocoptExit).left, [new Argument( null, '-o' )] );
				throw e;
			}
		}, DocoptExit );
	}

	function testDocopt() {
		var doc = 'Usage: prog [-v] A

             Options: -v  Be verbose.';
		same( Docopt.parse( doc, 'arg' ), { '-v' : false, 'A' : 'arg' } );
		same( Docopt.parse( doc, '-v arg' ), { '-v' : true, 'A' : 'arg' } );

		var doc = 'Usage: prog [-vqr] [FILE]
              prog INPUT OUTPUT
              prog --help

    Options:
      -v  print status messages
      -q  report only file names
      -r  show all occurrences of the same error
      --help

    ';
		var a = Docopt.parse( doc, '-v file.py' );
		same( a, {
			'-v' : true,
			'-q' : false,
			'-r' : false,
			'--help' : false,
			'FILE' : 'file.py',
			'INPUT' : null,
			'OUTPUT' : null,
		} );

		var a = Docopt.parse( doc, '-v' );
		same( a, {
			'-v' : true,
			'-q' : false,
			'-r' : false,
			'--help' : false,
			'FILE' : null,
			'INPUT' : null,
			'OUTPUT' : null,
		} );

		raises( function() {
			try {
				Docopt.parse( doc, '--fake' );
			} catch (e) {
				isTrue( ~/Warning: found unmatched \(duplicate\?\) arguments.*--fake/.match( e.message ) );
				same( (cast e : DocoptExit).collected, [] );
				same( (cast e : DocoptExit).left, [new Option( null, '--fake', 0, true )] );
				throw e;
			}
		}, DocoptExit );
		raises( function() {
			Docopt.parse( doc, '--hel' );
		} );
	}

	function testDocoptResultDictRepr() {
		var items:Dynamic = {};
		var o:ParsedOptions = items;
		equals( o.toString(), '{}' );

		var items:Dynamic = {
			'<z>' : null,
			'<a>' : null,
			'--foo' : 'abc',
			'--bar' : true
		};
		var o:ParsedOptions = items;
		equals( o.toString(), '{--bar: true,\n --foo: abc,\n <a>: null,\n <z>: null}' );
	}

	function testLanguageErrors() {
		raises( function() {
			try {
				Docopt.parse( 'no usage with colon here' );
			} catch (e) {
				isTrue( ~/Failed to parse doc: "usage:" section \(case-insensitive\) not found\. Check http:\/\/docopt\.org\/ for examples of how your doc should look\./.match( e.message ) );
				throw e;
			}
		}, DocoptLanguageError );

		raises( function() {
			try {
				Docopt.parse( 'usage: here \n\n and again usage: here' );
			} catch (e) {
				isTrue( ~/More than one "usage:" \(case-insensitive\) section found\./.match( e.message ) );
				throw e;
			}
		}, DocoptLanguageError );
	}

	function testIssue40() {
		raises( function() {
			try {
				Docopt.parse( 'usage: prog --help-commands | --help', '--help' );
			} catch (e) {
				isTrue( e.message.indexOf( 'usage: prog --help-commands | --help' ) == 0 );
				throw e;
			}
		} );
	}

	function testCountMultipleFlags() {
		same( Docopt.parse( 'usage: prog [-v]', '-v' ), { '-v' : true } );
		same( Docopt.parse( 'usage: prog [-vv]', '' ), { '-v' : 0 } );
		same( Docopt.parse( 'usage: prog [-vv]', '-v' ), { '-v' : 1 } );
		same( Docopt.parse( 'usage: prog [-vv]', '-vv' ), { '-v' : 2 } );

		raises( function() {
			try {
				Docopt.parse( 'usage: prog [-vv]', '-vvv' );
			} catch (e) {
				isTrue( ~/Warning: found unmatched \(duplicate\?\) arguments.*-v/.match( e.message ) );
				same( cast(e, DocoptExit).collected, [new Option( '-v', null, 0, 2 )] );
				same( cast(e, DocoptExit).left, [new Option( '-v', null, 0, true )] );
				throw e;
			}
		}, DocoptExit );

		same( Docopt.parse( 'usage: prog [-v | -vv | -vvv]', '-vvv' ), { '-v' : 3 } );
		same( Docopt.parse( 'usage: prog -v...', '-vvvvvv' ), { '-v' : 6 } );
		same( Docopt.parse( 'usage: prog [--ver --ver]', '--ver --ver' ), { '--ver' : 2 } );
	}

	function testAnyOptionsParameter() {
		raises( function() {
			try {
				Docopt.parse( 'usage: prog [options]', '-foo --bar --spam=eggs' );
			} catch (e) {
				isTrue( ~/Warning: found unmatched \(duplicate\?\) arguments.*-f.*-o.*-o.*--bar.*--spam.*eggs/.match( e.message ) );
				same( (cast e : DocoptExit).collected, [] );
				same( (cast e : DocoptExit).left, [
					new Option( '-f', null, 0, true ),
					new Option( '-o', null, 0, true ),
					new Option( '-o', null, 0, true ),
					new Option( null, '--bar', 0, true ),
					new Option( null, '--spam', 1, 'eggs' )
				] );
				throw e;
			}
		}, DocoptExit );

		raises( function() {
			try {
				Docopt.parse( 'usage: prog [options]', '--foo --bar --bar' );
			} catch (e) {
				isTrue( ~/Warning: found unmatched \(duplicate\?\) arguments.*--foo.*--bar.*--bar/.match( e.message ) );
				same( (cast e : DocoptExit).collected, [] );
				same( (cast e : DocoptExit).left, [
					new Option( null, '--foo', 0, true ),
					new Option( null, '--bar', 0, true ),
					new Option( null, '--bar', 0, true ),
				] );
				throw e;
			}
		}, DocoptExit );

		raises( function() {
			try {
				Docopt.parse( 'usage: prog [options]', '--bar --bar --bar -ffff' );
			} catch (e) {
				isTrue( ~/Warning: found unmatched \(duplicate\?\) arguments.*--bar.*--bar.*--bar.*-f.*-f.*-f.*-f/.match( e.message ) );
				same( (cast e : DocoptExit).collected, [] );
				same( (cast e : DocoptExit).left, [
					new Option( null, '--bar', 0, true ),
					new Option( null, '--bar', 0, true ),
					new Option( null, '--bar', 0, true ),
					new Option( '-f', null, 0, true ),
					new Option( '-f', null, 0, true ),
					new Option( '-f', null, 0, true ),
					new Option( '-f', null, 0, true ),
				] );
				throw e;
			}
		}, DocoptExit );

		raises( function() {
			try {
				Docopt.parse( 'usage: prog [options]', '--long=arg --long=another' );
			} catch (e) {
				isTrue( ~/Warning: found unmatched \(duplicate\?\) arguments.*--long.*arg.*--long.*another/.match( e.message ) );
				same( (cast e : DocoptExit).collected, [] );
				same( (cast e : DocoptExit).left, [new Option( null, '--long', 1, 'arg' ), new Option( null, '--long', 1, 'another' )] );
				throw e;
			}
		}, DocoptExit );
	}

	function testDefaultValueForPositionalArguments() {
		var doc = 'Usage: prog [--data=<data>...]\n
             Options:\n\t-d --data=<arg>    Input data [default: x]
          ';

		var a = Docopt.parse( doc, '' );
		same( a, { '--data' : ['x'] } );

		doc = 'Usage: prog [--data=<data>...]\n
		       Options:\n\t-d --data=<arg>    Input data [default: x y]
		    ';
		a = Docopt.parse( doc, '' );
		same( a, { '--data' : ['x', 'y'] } );

		doc = 'Usage: prog [--data=<data>...]\n
		       Options:\n\t-d --data=<arg>    Input data [default: x y]
		    ';
		a = Docopt.parse( doc, '--data=this' );
		same( a, { '--data' : ['this'] } );
	}

	function testIssue59() {
		same( Docopt.parse( 'usage: prog --long=<a>', '--long=' ), { '--long' : '' } );
		same( Docopt.parse( 'usage: prog -l <a>\noptions: -l <a>', ['-l', ''] ), { '-l' : '' } );
	}

	function testOptionsFirst() {
		same( Docopt.parse( 'usage: prog [--opt] [<args>...]', '--opt this that' ), {
			'--opt' : true,
			'<args>' : ['this', 'that'],
		} );

		same( Docopt.parse( 'usage: prog [--opt] [<args>...]', 'this that --opt' ), {
			'--opt' : true,
			'<args>' : ['this', 'that'],
		} );

		same(
			Docopt.parse( 'usage: prog [--opt] [<args>...]', 'this that --opt', { defaultHelp : true, optionsFirst : true } ),
			{ '--opt' : false, '<args>' : ['this', 'that', '--opt'] }
		);
	}

	function testIssue68OptionsShortcutDoesNotIncludeOptionsInUsagePattern() {
		var args = Docopt.parse( 'usage: prog [-ab] [options]\noptions: -x\n -y', '-ax' );
		// Need to use `is` (not `==`) since we want to make sure
		// that they are not 1/0, but strictly true/false:
		equals( args.get( '-a' ), true );
		equals( args.get( '-b' ), false );
		equals( args.get( '-x' ), true );
		equals( args.get( '-y' ), false );
	}

	function testIssue65EvaluateArgvWhenCalledNotWhenImported() {
		same( Docopt.parse( 'usage: prog [-ab]', '-a' ), { '-a' : true, '-b' : false } );
		same( Docopt.parse( 'usage: prog [-ab]', '-b' ), { '-a' : false, '-b' : true } );
	}

	function testIssue71DoubleDashIsNotAValidOptionArgument() {
		raises( function() {
			try {
				Docopt.parse( 'usage: prog [--log=LEVEL] [--] <args>...', '--log -- 1 2' );
			} catch (e) {
				isTrue( ~/--log requires argument/.match( e.message ) );
				same( (cast e : DocoptExit).collected, [] );
				same( (cast e : DocoptExit).left, [] );
				throw e;
			}
		}, DocoptExit );

		raises( function() {
			try {
				Docopt.parse( 'usage: prog [-l LEVEL] [--] <args>...\noptions: -l LEVEL', '-l -- 1 2' );
			} catch (e) {
				isTrue( ~/-l requires argument/.match( e.message ) );
				same( (cast e : DocoptExit).collected, [] );
				same( (cast e : DocoptExit).left, [] );
				throw e;
			}
		}, DocoptExit );
	}

	var optionExamples:Array<{inp:String, out:Array<Dynamic>}> = [
		{ inp : '', out : [] },
		{ inp : 'Some content\nbefore the first option.', out : [] },
		{ inp : '-f', out : [new Option( '-f', null, 0, false )] },
		{ inp : '-f  Description.', out : [new Option( '-f', null, 0, false )] },
		{ inp : '-f ARG  Description.', out : [new Option( '-f', null, 1, null )] },
		{
			inp : '-f ARG  Description. [default: 42]',
			out : [new Option( '-f', null, 1, '42' )]
		},
		{
			inp : '--foo',
			out : [new Option( null, '--foo', 0, false )]
		},
		{
			inp : '--foo  Description.',
			out : [new Option( null, '--foo', 0, false )]
		},
		{
			inp : '--foo ARG  Description.',
			out : [new Option( null, '--foo', 1, null )]
		},
		{
			inp : '--foo ARG  Description. [default: 42]',
			out : [new Option( null, '--foo', 1, '42' )]
		},
		// Options can wrap over multiple lines
		{
			inp : '\t --foo ARG, -f ARG  With a long
		   wrapped description
		     \t [default: 42]
		   ',
			out : [
				new Option( '-f', '--foo', 1, '42' )
			],
		},
		// Options can start after whitespace
		{ inp : '\t--foo=<arg>  [default: bar]', out : [new Option( null, '--foo', 1, 'bar' )], },
		{
			inp : ' \t -f ARG, --foo ARG  Description. [default: 42]',
			out : [new Option( '-f', '--foo', 1, '42' )],
		},
		// Options can start on the same line as an 'options:' heading
		{ inp : 'options:-f ARG, --foo ARG  Description. [default: 42]', out : [new Option( '-f', '--foo', 1, '42' )] },
		{
			inp : '  Special oPtioNs:  --foo ARG  Description. [default: 42]',
			out : [new Option( null, '--foo', 1, '42' )],
		},
		{
			inp : '  other options: --foo ARG  Description. [default: 42]',
			out : [new Option( null, '--foo', 1, '42' )],
		},
		{
			inp : '-a  This is the first option
		      -b=<x>  Options don\'t have to be in an options section
		  Options:
		      -c, --charlie  This describes the option.
		      --delta, -d
		          This option has the desc on another line.
		  --echo   This option starts after a blank line.
		      -f --foxtrot   This option has no comma
		  Other Options:
		      -g VAL     This option is after another section heading.
		                 [default: gval]
		  options:-h  This option is on the same line as a heading
		  oPtioNs:--india
		        oPtIons:  -j X
		                  [default: jval]
		      and more Options:  --k X  [default: kval]
		  ',
			out : [
				new Option( '-a', null, 0, false ),
				new Option( '-b', null, 1, null ),
				new Option( '-c', '--charlie', 0, false ),
				new Option( '-d', '--delta', 0, false ),
				new Option( null, '--echo', 0, false ),
				new Option( '-f', '--foxtrot', 0, false ),
				new Option( '-g', null, 1, 'gval' ),
				new Option( '-h', null, 0, false ),
				new Option( null, '--india', 0, false ),
				new Option( '-j', null, 1, 'jval' ),
				new Option( null, '--k', 1, 'kval' ),
			],
		},
		// Option with description (or other content) on following line.
		{
			inp : '
		  Options:
		      -a
		      -b
		   description of b
		      -c
		  Other Options:
		      -d
		  Other Options:-e
		  ',
			out : [
				new Option( '-a', null, 0, false ),
				new Option( '-b', null, 0, false ),
				new Option( '-c', null, 0, false ),
				new Option( '-d', null, 0, false ),
				new Option( '-e', null, 0, false ),
			],
		},
		// Option-like things which aren't actually options
		{
			inp : '
		  --option1 <x>  This really is an option.
		                 And it has a default [default: 42]
		  Talking about options:
		      Here we\'re talking about options and defaults, like [default: 3] and
		      options such as --foo, but we\'re not intending to define them. And
		      although the default of 3 I just mentioned does not get picked up as
		      the default of --option1, defined above.
		      But if we happen to start a line of our prose with an option, like
		      -b then we are unfortunately defining an option. And \'then\' acts as
		      an argument for -b, so it accepts an argument.
		      Options are also allowed to start on the same line as an option
		      heading, so this is an option:
		      options: --option2
		      And this also works after several words, so options: --option3  is
		      also an option. But options after other heading-like things aren\'t
		      picked up, so this isn\'t an option:
		      things: --not-an-option
		  -o, --option4 <x>  This is also a real option
		  ',
			out : [
				new Option( null, '--option1', 1, '42' ),
				new Option( '-b', null, 1, null ),
				new Option( null, '--option2', 0, false ),
				new Option( null, '--option3', 0, false ),
				new Option( '-o', '--option4', 1, null ),
			],
		}
	];

	function testParseOptions() {
		for( example in optionExamples ) {
			same( parseOptions( example.inp ), example.out );
		}
	}

	var sections = [
		// before
		[
			{ val : '', id : 'empty' },
			{ val : 'This is a prog\n', id : '1line' },
			{ val : 'This is a prog\n\nInfo:\n Blah blah\n\nIngredients in pork sausage:\nBlah blah\n', id : 'preceding_sections' }
		],
		// header
		[
			{ val : 'usage:', id : 'simple' },
			{ val : 'uSaGe:', id : 'odd_case' },
			{ val : 'My Program\'s Usage:', id : 'long' },
			{ val : '  Indented Usage:', id : 'indented' }
		],
		// body
		[
			{ val : 'prog [options]', id : 'simple' },
			{ val : ' prog [options]', id : 'space_simple' },
			{ val : '\tprog [options]', id : 'tab_simple' },
			{ val : ' \t prog [options]', id : 'WS_simple' },
			{ val : '\n prog [options]', id : 'LF_simple' },
			{ val : '\n prog [options]\n', id : 'LF_simple_LF' },
			{ val : 'prog [options] cmd1\n prog [options] cmd2\n', id : 'multiple_LF' },
			{ val : '\n prog [options] cmd1\n prog [options] cmd2', id : 'LF_multiple' },
			{ val : '\n prog [options] cmd1\n prog [options] cmd2\n', id : 'LF_multiple_LF' },
			{
				val : '
 prog [options] cmd1
   [--foo --bar]
   [--baz --boz]
 prog [options] cmd2
',
				id : 'wrapped_arguments'
			}
		],
		// after
		[
			{ val : '', id : 'empty' },
			{ val : 'This can be\nany content.\n', id : 'text' },
			{ val : 'Options: -a  All', id : 'single_line' }
		]
	];

	function testParseDocstringSections() {
		var i = 0;
		for( before in sections[0] ) {
			for( header in sections[1] ) {
				for( body in sections[2] ) {
					for( after in sections[3] ) {
						var bodyVal = body.val;
						if( after.val != '' && bodyVal.charAt( bodyVal.length - 1 ) != '\n' ) {
							bodyVal = bodyVal + '\n';
						}
						var docstring = before.val + header.val + bodyVal + after.val;
						var sections:DocSections = parseDocstringSections( docstring );
						equals( before.val, sections.beforeUsage, before.id );
						equals( header.val, sections.usageHeader, header.id );
						equals( bodyVal, sections.usageBody, body.id );
						equals( after.val, sections.afterUsage, after.id );
					}
				}
			}
		}
	}

	var invalidDocstring = [
		{ val : '', id : 'empty' },
		{
			val : '
            This doc has no usage heading

                myprog [options]

            Options:
                --foo
                --bar
            ',
			id : 'no_usage_heading'
		}
	];

	function testParseDocstringSectionsReportsInvalidDocstrings() {
		for( i in invalidDocstring ) {
			raises( function() {
				try {
					parseDocstringSections( i.val );
				} catch (e) {
					isTrue( e.message.indexOf( 'Failed to parse doc: "usage:" section (case-insensitive) not found' ) == 0, i.id );
					throw e;
				}
			}, DocoptLanguageError );
		}
	}

	var docError = [
		{
			doc : '
My prog.

Usage:
    myprog [options]
    Options:
        --foo
        --bar
',
			error : 'Failed to parse docstring: "options:" (case-insensitive) was found in "usage:" section.',
			id : 'options_in_usage'
		},
		{
			doc : '
My prog.

Usage:
    myprog [options]

More Usage:
    Blah blah.
',
			error : 'Failed to parse docstring: More than one "usage:" (case-insensitive) section found.',
			id : "multiple_usage_sections"
		},
		{
			doc : '
This docstring has nothing in its usage.

Usage:',
			error : 'Failed to parse docstring: "usage:" section is empty.',
			id : "empty_usage_section"
		},
		{
			doc : '
This docstring has only whitespace in its usage.

Usage:

Options:',
			error : 'Failed to parse docstring: "usage:" section is empty.',
			id : "whitespace_usage_section"
		}
	];

	function testLintDocstring() {
		for( i in docError ) {
			var docSections = parseDocstringSections( i.doc );
			raises( function() {
				try {
					lintDocstring( docSections );
				} catch (e) {
					isTrue( e.message.indexOf( i.error ) != -1, i.id );
					throw e;
				}
			}, DocoptLanguageError );
		}
	}
}
