import haxe.macro.Expr;

function build():Array<Field> {
	var fields = haxe.macro.Context.getBuildFields();
	var p = haxe.macro.Context.currentPos();

	var src = sys.io.File.getContent( haxe.macro.Context.resolvePath( haxe.macro.Context.getPosInfos( p ).file ) );
	src = ~/\r/g.replace( src, '' );

	var re = ~/\/\*{1,2}\n*(.*?)\*{1,2}\//ms;
	var lines = if( re.match( src ) ) {
		re.matched( 1 ).split( '\n' );
	} else {
		[];
	}
	var indent = -1;
	var i = 0;
	while( i < lines.length ) {
		var line = lines[i];
		if( line.length > 0 ) {
			if( indent == -1 ) {
				var r = ~/^\s*/;
				r.match( line );
				indent = r.matchedPos().len;
			}
			lines[i] = line.substr( indent );
		}
		i++;
	}
	var doc = lines.join( '\n' );

	fields.push( {
		name : 'getDoc',
		access : [APrivate],
		kind : FFun( {
			args : [],
			expr : macro return $v{doc}
		} ),
		pos : p
	} );

	try {
		var o = docopt.Docopt.parse( doc, '', { completion : true } );
		fields.push( {
			name : 'args',
			pos : p,
			kind : FVar( null, macro $v{o} ),
			access : [APublic],
		} );
	} catch (e) {
		haxe.macro.Context.fatalError( e.message, p );
		return fields;
	}

	fields.push( {
		name : 'setArgs',
		access : [APrivate],
		kind : FFun( {
			args : [{ name : 'v', type : macro :Dynamic }],
			expr : macro this.args = v
		} ),
		pos : p
	} );

	var cl = haxe.macro.Context.getLocalClass().toString();
	fields.push( {
		name : 'main',
		access : [APublic, AStatic],
		kind : FFun( {
			args : [],
			ret : null,
			expr : macro $b{
				[{ expr : ENew( { name : cl, pack : [] }, [] ), pos : p }]
			},
			params : []
		} ),
		pos : p
	} );

	return fields;
}
