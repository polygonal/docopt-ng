package docopt;

@:structInit
@:publicFields
class DocoptOptions {

	var defaultHelp = true;
	var optionsFirst = false;
	var moreMagic = false;
	var version:String = null;
	var completion = false;
}

class Docopt {

	public static function parse(docstring:String, args:Dynamic = '', ?opt:DocoptOptions):docopt.ParsedOptions {
		opt = opt ?? {};
		var sections = parseDocstringSections( docstring );
		lintDocstring( sections );

		var usage = sections.usageHeader + sections.usageBody;
		var options:Array<docopt.Option> = [];
		options = options.concat( parseOptions( sections.beforeUsage ) );
		options = options.concat( parseOptions( sections.afterUsage ) );

		var pattern = parsePattern( formalUsage( sections.usageBody ), options );
		var patternOptions = new docopt.HashSet(...pattern.flat( new docopt.Option() ) );
		for( optionsShortcut in pattern.flat( new docopt.OptionsShortcut() ) ) {
			optionsShortcut.children = [];
			for( opt in options ) {
				if( !patternOptions.has( opt ) ) {
					optionsShortcut.children.push( opt );
				}
			}
		}

		var parsedArgVector = parseArgv( new docopt.Tokens( args ), options, opt.optionsFirst, opt.moreMagic );

		extras( opt.defaultHelp, opt.version, parsedArgVector, docstring );

		var tuple = pattern.fix().match( parsedArgVector );

		var matched = tuple.matched;
		var left = tuple.left;
		var collected = tuple.collected;
		if( #if macro opt.completion || #end matched && left.length == 0 ) {
			var o = new docopt.ParsedOptions();
			for( i in pattern.flat().concat( collected ) ) {
				Reflect.setField( o, i.name, i.value );
			}
			if( opt.completion ) {
				o = fixIdentifiers( o );
			}
			return o;
		}
		if( left.length > 0 ) {
			throw new docopt.DocoptExit( 'Warning: found unmatched (duplicate?) arguments ${left}\n$usage', collected, left );
		}
		throw new docopt.DocoptExit( usage, collected, left );
	}
}

function formalUsage(usage:String):String {
	var tmp = usage.pysplit();
	var programName = tmp.shift();
	var tokens = tmp;
	return '( ' + tokens.map( s -> s == programName ? ') | (' : s ).join( ' ' ) + ' )';
}

function extras(defaultHelp:Bool, version:String, options:Array<Pattern>, docstring:String) {
	if( defaultHelp ) {
		for( o in options ) {
			if( o.name == '-h' || o.name == '--help' && o.value ) {
				throw new DocoptInfo( docstring.strip( '\n' ) );
			}
		}
	}
	if( version != null ) {
		for( o in options ) {
			if( o.name == '--version' && o.value ) {
				throw new DocoptInfo( version );
			}
		}
	}
}

function parseOptions(s:String):Array<Option> {
	var options = [];
	var state = 0;
	var i = 0;
	var buf = '';
	var newline = false;
	var newlineChars = '';

	var last:String = null;
	var lastnewline:String = null;

	while( i < s.length ) {
		var c = s.charAt( i++ );
		switch state {
			case 0:
				if( c == '-' ) {
					state = 1;
					buf = '-';
					if( s.charAt( i ) == '-' ) {
						buf = '--';
						i++;
					}
				}

			case 1:
				if( c == '-' && newline ) {
					var t = newlineChars;
					var indent = false;
					if( last != null ) indent = ~/\s+$/.match( last ) || ~/options:[ \t]*$/i.match( last );

					if( lastnewline != null ) {

						if( ~/\s*options:[ \t]*$/i.match( lastnewline ) ) {
							indent = true;
						} else if( ~/\S/.match( lastnewline ) ) {
							indent = false;
						}
					}

					if( last == null || indent ) {
						options.push( Option.parse( buf ) );
					}
					last = buf;
					lastnewline = newlineChars;
					if( i == s.length ) {
						return options;
					}
					i--;
					state = 0;
					newline = false;
					buf = '';
				} else {
					if( c == '\n' ) {
						newline = true;
						newlineChars = '';
					} else {
						buf += c;
						newlineChars += c;
					}
				}
		}
	}

	if( state == 1 ) {
		var indent = false;
		if( last != null ) indent = ~/\s+$/.match( last ) || ~/options:[ \t]*$/i.match( last );
		if( last == null || indent ) {
			options.push( Option.parse( buf ) );
		}
	}

	return options;
}

function parseLonger(tokens:Tokens, options:Array<Option>, argv = false, moreMagic = false):Array<Pattern> {
	var current_token = tokens.move();
	if( current_token == null || !current_token.startsWith( '--' ) ) {
		throw new haxe.Exception( 'parseLonger got what appears to be an invalid token: ${current_token}' );
	}

	var p = current_token.partition( '=' );
	var longer = p[0];
	var maybeEq = p[1];
	var maybeValue = p[2];

	var value = if( maybeEq == '' && maybeValue == '' ) null; else maybeValue;

	var similar = options.filter( o -> o.longer != null && longer == o.longer );

	var f = o -> o.longer != null && longer.indexOf( o.longer ) != -1 && o.longer.startsWith( longer );
	var start_collision = options.filter( f ).length > 1;

	var o:Option = null;

	if( argv && similar.length == 0 && !start_collision ) {
		f = o -> o.longer != null && longer.indexOf( o.longer ) != -1 && o.longer.startsWith( longer );
		similar = options.filter( f );
	}
	// try advanced matching
	if( moreMagic && similar.length == 0 ) {
		var corrected:Array<Array<Dynamic>> = [];
		for( o in options ) {
			if( o.longer != null && levenshteinNorm( longer, o.longer ) < 0.25 ) {
				corrected.push( [longer, o] );
			}
		}
		if( corrected.length > 0 ) {
			print( 'NB: Corrected ${corrected[0][0]} to ${corrected[0][1].longer}' );
		}
		similar = [for( i in corrected ) i[1]];
	}

	if( similar.length > 1 ) {
		throw new DocoptLanguageError( '${longer} is not a unique prefix: ${similar}?' );
	} else if( similar.length < 1 ) {
		var argcount = maybeEq == '=' ? 1 : 0;
		o = new Option( null, longer, argcount );
		options.push( o );
		if( tokens.errorClass == DocoptExit )
			o = new Option( null, longer, argcount, argcount > 0 ? value : true );
	} else {
		o = new Option( similar[0].short, similar[0].longer, similar[0].argcount, similar[0].value );
		if( o.argcount == 0 ) {
			if( value != null )
				throw tokens.error( '${o.longer} must not have an argument' );
		} else {
			if( value == null ) {
				if( [null, '--'].indexOf( tokens.current() ) != -1 )
					throw tokens.error( '${o.longer} requires argument' );

				value = tokens.move();
			}
		}
		if( tokens.errorClass == DocoptExit )
			o.value = value != null ? value : true;
	}

	return [o];
}

function parseShorts(tokens:Tokens, options:Array<Option>, moreMagic = false):Array<Pattern> {
	var token = tokens.move();
	if( token == null || !token.startsWith( '-' ) || token.startsWith( '--' ) ) {
		throw new DocoptLanguageError( 'parseShorts got what appears to be an invalid token: ${token}' );
	}
	var left = token.lstrip( '-' );
	var parsed = new Array<Pattern>();

	while( left != '' ) {
		var short = '-' + left.charAt( 0 );
		left = left.substr( 1 );

		var transformations = [x->x];
		if( moreMagic ) {
			transformations.push( x -> x.toLowerCase() );
			transformations.push( x -> x.toUpperCase() );
		}

		var similar = new Array<Option>();
		var deAbbreviated = false;

		var transformName:String;
		var transform:String->String = null;

		for( i in 0...transformations.length ) {
			var key = i == 1 ? 'lowercase' : (i == 2 ? 'uppercase' : null);
			transformName = key;
			transform = transformations[i];
			var transformed = [];
			for( o in options ) {
				if( o.short != null ) {
					transformed.push( transform( o.short ) );
				}
			}
			transformed.removeDuplicates();

			var noCollisions = 0;
			for( o in options ) {
				if( o.short != null && transformed.count( transform( o.short ) ) == 1 ) {
					noCollisions++;
				}
			}
			if( noCollisions > 0 ) {
				for( o in options ) {
					if( o.short != null && transform( o.short ) == transform( short ) )
						similar.push( o );
				}
				if( similar.length > 0 ) {
					if( transformName != null ) {
						print( 'NB: Corrected ${short} to ${similar[0].short} via ${transformName}' );
					}
					break;
				}
			}

			if( similar.length == 0 && moreMagic ) {
				var abbreviated = [];
				for( o in options ) {
					if( o.longer != null && o.short == null ) {
						abbreviated.push( transform( o.longer.substring( 1, 3 ) ) );
					}
				}
				for( o in options ) {
					if( o.short != null && o.longer == null ) {
						abbreviated.push( transform( o.short ) );
					}
				}
				var nonredundantlyAbbreviatedOptions = [];
				for( o in options ) {
					if( o.longer != null && abbreviated.count( short ) == 1 ) {
						nonredundantlyAbbreviatedOptions.push( o );
					}
				}
				var noCollisions = nonredundantlyAbbreviatedOptions.length == abbreviated.length;
				for( o in options ) {
					if( o.short == null && o.longer != null && transform( short ) == transform( o.longer.substring( 1, 3 ) ) ) {
						similar = [o];
						print( 'Corrected ${short} to ${similar[0].longer} via abbreviation (case change: ${transformName})' );
						break;
					}
				}
				if( similar.length > 0 ) {
					deAbbreviated = true;
					break;
				}
			}
		}

		var o:Option = null;
		if( similar.length > 1 ) {
			throw new DocoptLanguageError( '${short} is specified ambiguously ${similar.length} times' );
		} else if( similar.length < 1 ) {
			o = new Option( short, null, 0 );
			options.push( o );
			if( tokens.errorClass == DocoptExit )
				o = new Option( short, null, 0, true );
		} else {
			var optionShortValue = deAbbreviated ? null : transform( short );

			o = new Option( optionShortValue, similar[0].longer, similar[0].argcount, similar[0].value, );
			var value = null;
			var currentToken = tokens.current();
			if( o.argcount != 0 ) {
				if( left == '' ) {
					if( currentToken == null || currentToken == '--' )
						throw tokens.error( '$short requires argument' );
					else
						value = tokens.move();
				} else {
					value = left;
					left = "";
				}
			}
			if( tokens.errorClass == DocoptExit )
				o.value = value != null ? value : true;
		}
		parsed.push( o );
	}
	return parsed;
}

function parsePattern(source:String, options:Array<Option>) {
	var tokens = Tokens.fromPattern( source );
	var result = parseExpr( tokens, options );
	if( tokens.current() != null ) {
		throw new DocoptLanguageError( 'unexpected ending: "${tokens.join( " " )}"' );
	}
	return new Required(...result );
}

function parseExpr(tokens:Tokens, options:Array<Option>):Array<Pattern> {
	var result:Array<Pattern> = [];
	var seq0 = parseSeq( tokens, options );

	if( tokens.current() != '|' ) {
		return seq0;
	}
	if( seq0.length > 1 ) {
		result.push( new Required(...seq0 ) );
	} else {
		for( i in seq0 )
			result.push( i );
	}

	while( tokens.current() == '|' ) {
		tokens.move();
		var seq1 = parseSeq( tokens, options );
		if( seq1.length > 1 ) {
			result.push( new Required(...seq1 ) );
		} else {
			for( i in seq1 )
				result.push( i );
		}
	}
	return [new Either(...result )];
}

function parseSeq(tokens:Tokens, options:Array<Option>) {
	var result = [];
	var chars = [null, ']', ')', '|'];
	while( !chars.includes( tokens.current() ) ) {
		var atom = parseAtom( tokens, options );
		if( tokens.current() == '...' ) {
			atom[0] = new OneOrMore(...atom );
			tokens.move();
		}
		for( i in atom )
			result.push( i );
	}
	return result;
}

function parseAtom(tokens:Tokens, options):Array<Pattern> {
	var token = tokens.current();
	if( token == null ) {
		return [new Command( tokens.move() )];
	}

	return if( '(['.contains( token ) ) {
		tokens.move();
		var matching = token == '(' ? ')' : ']';
		var expr = parseExpr( tokens, options );
		var matchedPattern:Pattern = token == '(' ? new Required(...expr ) : new NotRequired(...expr );
		if( tokens.move() != matching ) {
			throw new DocoptLanguageError( 'unmatched "${token}"' );
		}
		[matchedPattern];
	} else if( token == 'options' ) {
		tokens.move();
		[new OptionsShortcut()];
	} else if( token.startsWith( '--' ) && token != '--' ) {
		parseLonger( tokens, options );
	} else if( token.startsWith( '-' ) && !['-', '--'].includes( token ) ) {
		parseShorts( tokens, options );
	} else if( (token.startsWith( '<' ) && token.endsWith( '>' )) || token.isupper() ) {
		[new Argument( tokens.move() )];
	} else [new Command( tokens.move() )];
}

function parseArgv(tokens:Tokens, options:Array<Option>, optionsFirst = false, moreMagic = false):Array<Pattern> {
	var isNumber = (x) -> !Math.isNaN( Std.parseFloat( x ) );
	var parsed = new Array<Pattern>();
	var currentToken = tokens.current();
	while( currentToken != null ) {
		if( currentToken == "--" ) {
			return parsed.concat( [for( v in tokens ) new Argument( null, v )] );
		} else if( currentToken.startsWith( "--" ) ) {
			parsed = parsed.concat( parseLonger( tokens, options, true, moreMagic ) );
		} else if( currentToken.startsWith( "-" ) && currentToken != "-" && !isNumber( currentToken ) ) {
			parsed = parsed.concat( parseShorts( tokens, options, moreMagic ) );
		} else if( optionsFirst ) {
			return parsed.concat( [for( v in tokens ) new Argument( null, v )] );
		} else {
			parsed.push( new Argument( null, tokens.move() ) );
		}
		currentToken = tokens.current();
	}
	return parsed;
}

function parseDocstringSections(s:String):DocSections {
	var sections = new DocSections();
	var matched = false;

	var r = ~/(.*?)(\busage:)(.*)/is;
	if( r.match( s ) ) {
		// before + `usage:` header
		sections.beforeUsage = r.matched( 1 );

		if( sections.beforeUsage.indexOf( '\n' ) == -1 ) {
			sections.beforeUsage = '';
			sections.usageHeader = r.matched( 1 ) + r.matched( 2 );
		} else {
			var t = sections.beforeUsage;
			var i = t.lastIndexOf( '\n' );
			sections.beforeUsage = t.substr( 0, i + 1 );

			sections.usageHeader = t.substr( i + 1 ) + r.matched( 2 );
		}
		s = r.matched( 3 );
		matched = true;

		sections.usageBody = '';
		sections.afterUsage = '';

		inline function appendBody(v) {
			sections.usageBody += v;
		}
		inline function appendAfter(v) {
			sections.afterUsage += v;
		}

		var newline = false;
		var isWhite = v -> !~/\S/.match( v );
		var isIndented = v -> ~/^\s+/.match( v );
		var state = 0;

		var r = ~/\n{1}/g;
		var lines = r.split( s );
		for( i in 0...lines.length - 1 ) {
			lines[i] = lines[i] + '\n';
		}
		for( line in lines ) {
			switch state {
				case 0:
					// no usage body lines yet
					if( line == '\n' ) {
						if( !newline )
							appendBody( line );
						else {
							appendAfter( line );
							state = 2;
						}
						newline = true;
						continue;
					}

					if( isIndented( line ) ) {
						appendBody( line );
						state = 1;
						continue;
					}

					if( !isWhite( line ) ) {
						appendBody( line );
						state = 1;
					}

				case 1:
					// one usage body line
					if( line == '\n' ) {
						state = 2;
						appendAfter( line );
						continue;
					}

					if( isIndented( line ) ) {
						appendBody( line );
					} else {
						appendAfter( line );
						state = 2;
					}

				case 2:
					appendAfter( line );
			}
		}

		return sections;
	}

	throw new DocoptLanguageError( 'Failed to parse doc: "usage:" section (case-insensitive) not found. Check http://docopt.org/ for examples of how your doc should look.' );
}

function lintDocstring(sections:DocSections) {
	if( ~/options:/i.match( sections.usageBody ) ) {
		throw new DocoptLanguageError( 'Failed to parse docstring: "options:" (case-insensitive) was found in "usage:" section. Use a blank line after the usage, or start the next section without leading whitespace.' );
	}
	if( ~/usage:/i.match( sections.usageBody + sections.afterUsage ) ) {
		throw new DocoptLanguageError( 'Failed to parse docstring: More than one "usage:" (case-insensitive) section found.' );
	}
	if( StringTools.trim( sections.usageBody ) == '' ) {
		throw new DocoptLanguageError( 'Failed to parse docstring: "usage:" section is empty. Check http://docopt.org/ for examples of how your doc should look.' );
	}
}

function transform(pattern:Pattern):Either {
	var result = [];
	var groups:Array<Array<Pattern>> = [[pattern]];

	while( groups.length > 0 ) {
		var children = groups.shift();
		var parents:Array<Class<Pattern>> = [Required, NotRequired, OptionsShortcut, Either, OneOrMore];

		var found = false;
		for( p in parents ) {
			for( c in children ) {
				if( p == c.type ) {
					found = true;
					break;
				}
				if( found )
					break;
			}
		}
		if( found ) {
			var f = function(x:Pattern) {
				for( p in parents ) {
					if( p == x.type )
						return true;
				}
				return false;
			}
			var child = Lambda.filter( children, f )[0];
			children.remove( child );

			if( child is Either ) {
				for( c in child.children ) {
					groups.push( [c].concat( children ) );
				}
			} else if( child is OneOrMore ) {
				var t = child.children.copy();
				groups.push( child.children.concat( t ).concat( children ) );
			} else {
				groups.push( child.children.concat( children ) );
			}
		} else {
			result.push( children );
		}
	}
	return new Either(...[for( e in result ) new Required(...e )] );
}

function levenshteinNorm(source:String, target:String):Float {
	var distance = levenshtein( source, target );
	return distance / Math.max( source.length, target.length );
}

function levenshtein(source:String, target:String):Int {
	var sLen = source.length;
	var tLen = target.length;
	var matrix:Array<Array<Float>> = [];
	var i = 0, j;
	while( i <= sLen ) {
		matrix[i] = [];
		j = 0;
		while( j <= tLen ) {
			matrix[i][j] = (i == 0 ? j : (j == 0 ? i : 0));
			j++;
		}
		i++;
	}
	i = 1;
	while( i <= sLen ) {
		j = 1;
		while( j <= tLen ) {
			var delDist = matrix[i - 1][j] + 1;
			var insDist = matrix[i][j - 1] + 1;
			var subTransCost = source.charAt( i - 1 ) == target.charAt( j - 1 ) ? 0 : 1;
			var subDist = matrix[i - 1][j - 1] + subTransCost;
			matrix[i][j] = Math.min( Math.min( delDist, insDist ), subDist );
			j++;
		}
		i++;
	}
	return Std.int( matrix[sLen][tLen] );
}

function print(v) {
	#if sys
	Sys.println( v );
	#elseif js
	js.Browser.console.log( v );
	#end
}

function fixIdentifiers(o:Dynamic) {
	// If both short and long forms of an option are present,
	// remove the short form.
	var s = new haxe.ds.StringMap<Bool>();
	var l = new haxe.ds.StringMap<Bool>();
	for( key in Reflect.fields( o ) ) {
		if( ~/--*(\S+)/.match( key ) ) {
			var v = Reflect.field( o, key );
			if( key.length == 2 ) {
				s.set( key, v );
			} else {
				l.set( key, v );
			}
		}
	}
	for( lk => lv in l ) {
		var sk = '-' + lk.charAt( 2 );
		if( s.exists( sk ) ) {
			var sv = s.get( sk );
			// Only remove if both are booleans, e.g.:
			// skip in case "[--option] [-o]" or "[--option=v] [-o]"
			if( sv is Bool && lv is Bool ) {
				Reflect.deleteField( o, sk );
				Reflect.setField( o, lk, lv || sv );
			}
		}
	}

	// Remove leading dashes from option names,
	// but only if the resulting name does not conflict with any other key.
	var options = new haxe.ds.StringMap<Dynamic>();
	for( key in Reflect.fields( o ) ) {
		if( ~/--*(\S+)/.match( key ) ) {
			options.set( key, Reflect.field( o, key ) );
		}
	}
	for( k => v in options ) {
		var pretty = ~/^-{1,2}/.replace( k, '' );
		if( !Reflect.hasField( o, pretty ) ) {
			Reflect.deleteField( o, k );
			Reflect.setField( o, pretty, v );
		}
	}

	// If there are no conflicts (both "ARG" and "<arg>" are defined),
	// transform positional arguments to lowercase.
	var upper = [];
	var angular = [];
	for( key in Reflect.fields( o ) ) {
		if( key == key.toUpperCase() ) {
			upper.push( key.toLowerCase() );
		}
		var re = ~/<(\w+)>/;
		if( re.match( key ) ) {
			angular.push( re.matched( 1 ) );
		}
	}
	for( i in upper ) {
		if( !angular.contains( i ) ) {
			var save = Reflect.field( o, i.toUpperCase() );
			Reflect.deleteField( o, i.toUpperCase() );
			Reflect.setField( o, i, save );
		}
	}

	// Remove < > from <positional> arguments if possible.
	var pos = new haxe.ds.StringMap<Dynamic>();
	for( key in Reflect.fields( o ) ) {
		if( ~/^<.*?>$/.match( key ) ) {
			pos.set( key, Reflect.field( o, key ) );
		}
	}
	for( k => v in pos ) {
		var pretty = ~/[<>]/g.replace( k, '' );
		if( !Reflect.hasField( o, pretty ) ) {
			Reflect.deleteField( o, k );
			Reflect.setField( o, pretty, v );
		}
	}

	// Replace invalid variable characters with underscores.
	var out:Dynamic = {};
	for( k in Reflect.fields( o ) ) {
		var v = Reflect.field( o, k );
		k = ~/[^A-Za-z0-9\*]+/g.replace( k, '_' );
		if( v is Array && (cast v : Array<Dynamic>).length == 0 ) {
			(cast v : Array<Dynamic>).push( '' );
		}
		Reflect.setField( out, k, v );
	};

	return out;
}
