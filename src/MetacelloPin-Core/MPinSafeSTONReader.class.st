"
I am a STON reader that signals `MPinError` on a class reference. The Tonel metadata of a
remote baseline, the answers of a host such as GitHub and `metacello.lock` files are untrusted,
and plain `STON fromString:` would instantiate any class named in them (`Foo { ... }`), while
all of them need only literals, lists and maps.
"
Class {
	#name : #MPinSafeSTONReader,
	#superclass : #STONReader,
	#category : #'MetacelloPin-Core-Reading'
}

{ #category : #private }
MPinSafeSTONReader >> lookupClass: aSymbol [

	^ MPinError signal: 'class reference not allowed: ' , aSymbol
]

{ #category : #reading }
MPinSafeSTONReader class >> read: aString [
	"Answer the value in aString, STON or JSON, or signal MPinError."

	^ [ (self on: aString readStream) next ]
		  on: Error - MPinError
		  do: [ :error |
			  MPinError signal: (error messageText ifNil: [ error class name asString ]) ]
]
