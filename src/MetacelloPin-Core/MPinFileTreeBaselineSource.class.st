"
I am a baseline in a FileTree directory, such as `BaselineOfX.package/BaselineOfX.class`.
Its `instance` directory has one file per method, such as `baseline..st`: a line with the
protocol, then the source.
"
Class {
	#name : #MPinFileTreeBaselineSource,
	#superclass : #MPinFileBaselineSource,
	#category : #'MetacelloPin-Core-Reading'
}

{ #category : #testing }
MPinFileTreeBaselineSource class >> canRead: aFileReference [

	| basename |
	basename := aFileReference basename.
	^ (basename beginsWith: 'BaselineOf') and: [
		  (basename endsWith: '.class') and: [
			  basename size > 'BaselineOf.class' size and: [ (aFileReference / 'instance') isDirectory ] ] ]
]

{ #category : #accessing }
MPinFileTreeBaselineSource >> className [

	^ file basename withoutSuffix: '.class'
]

{ #category : #private }
MPinFileTreeBaselineSource >> methodFiles [

	^ ((file / 'instance') files select: [ :each | each basename endsWith: '.st' ])
		  sorted: [ :a :b | a basename < b basename ]
]

{ #category : #accessing }
MPinFileTreeBaselineSource >> methods [

	^ self methodFiles collect: [ :each |
		  self methodFrom: (MPinScanner fileTreeSourceIn: each contents) ]
]

{ #category : #accessing }
MPinFileTreeBaselineSource >> repository [

	^ 'filetree://' , file parent parent fullName
]

{ #category : #private }
MPinFileTreeBaselineSource >> rewrite: aFile with: aRewriter [

	| contents source found rewritten |
	contents := aFile contents.
	source := MPinScanner fileTreeSourceIn: contents.
	found := (self methodFrom: source) occurrences.
	rewritten := aRewriter pinSource: source occurrences: found.
	rewritten = source ifFalse: [
		aFile mpinReplaceContents:
			(contents first: contents size - source size) , rewritten ].
	^ found
]

{ #category : #rewriting }
MPinFileTreeBaselineSource >> rewriteWith: aRewriter [

	^ self methodFiles flatCollect: [ :each | self rewrite: each with: aRewriter ]
]

{ #category : #accessing }
MPinFileTreeBaselineSource >> superclassName [
	"Without properties.json, assume there is nothing to inherit."

	| properties map |
	properties := file / 'properties.json'.
	properties exists ifFalse: [ ^ 'BaselineOf' ].
	map := MPinSafeSTONReader read: properties contents.
	^ map isDictionary
		  ifTrue: [ (map at: 'super' ifAbsent: [ 'BaselineOf' ]) asString ]
		  ifFalse: [ 'BaselineOf' ]
]
