package docopt;

inline function assert(predicate:Bool, ?message:String) {
	#if debug
	if( !predicate ) throw new haxe.Exception( 'Assertion failed' + (message != null ? ': $message' : '') );
	#end
}
