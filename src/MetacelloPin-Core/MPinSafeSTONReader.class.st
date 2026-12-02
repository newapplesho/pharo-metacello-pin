"
I am a STON reader that signals `MPinError` on a class reference. The Tonel metadata of a
remote baseline and GitHub API answers are untrusted, and plain `STON fromString:` would
instantiate any class named in them (`Foo { ... }`), while both need only literals, lists
and maps.
"
Class {
	#name : #MPinSafeSTONReader,
	#superclass : #STONReader,
	#category : #'MetacelloPin-Core'
}

{ #category : #private }
MPinSafeSTONReader >> lookupClass: aSymbol [

	^ MPinError signal: 'class reference not allowed in Tonel metadata: ' , aSymbol
]
