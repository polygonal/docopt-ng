package docopt;

class Ext {

	public static function isWhite(v:String):Bool {
		return !~/\S/.match( v );
	}

	public static function isupper(v:String):Bool {
		return v.toUpperCase() == v && v.toLowerCase() != v;
	}

	public static function pysplit(v:String):Array<String> {
		if( !~/\S/.match( v ) ) {
			return [];
		}
		return ~/\s+/g.split( StringTools.trim( v ) );
	}

	public static function lstrip(v:String, char:String):String {
		var i = 0;
		while( v.charAt( i ) == char && i < v.length ) i++;
		return v.substr( i );
	}

	public static function strip(v:String, char:String):String {
		return rstrip( lstrip( v, char ), char );
	}

	public static function rstrip(v:String, char:String):String {
		var i = v.length - 1;
		while( v.charAt( i ) == char && i > -1 ) i--;
		return v.substring( 0, i + 1 );
	}

	public static function startsWith(v:String, searchString:String):Bool {
		return v.indexOf( searchString ) == 0;
	}

	public static function contains(v:String, searchString:String) {
		return v.indexOf( searchString ) != -1;
	}

	public static function partition(v:String, sep:String):Array<String> {
		if( v.indexOf( sep ) == -1 ) {
			return [v, '', ''];
		}
		var p = v.split( sep );
		return [p[0], sep, p[1]];
	}

	public static function endsWith(v:String, searchString:String):Bool {
		if( searchString.length == 0 ) {
			return true;
		}
		if( searchString.length > v.length ) {
			return false;
		}
		var endPortion = v.substr( v.length - searchString.length );
		return endPortion == searchString;
	}

	public static function includes<T>(arr:Array<T>, searchValue:T):Bool {
		return arr.indexOf( searchValue ) != -1;
	}

	public static function removeDuplicates<T>(arr:Array<T>) {
		var k = arr.length;
		var i = 0;
		while( i < k ) {
			var a = arr[i];
			var j = i + 1;
			while( j < k ) {
				if( arr[j] == arr[i] ) {
					arr.splice( j, 1 );
					k--;
					continue;
				}
				j++;
			}
			i++;
		}
	}

	public static function count<T>(arr:Array<T>, searchValue:T):Int {
		var n = 0;
		for( i in 0...arr.length ) {
			if( arr[i] == searchValue ) {
				n++;
			}
		}
		return n;
	}
}
