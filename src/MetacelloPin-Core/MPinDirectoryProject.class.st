"
I am a directory of Tonel or FileTree packages. Pinning and updating rewrite the baselines
below me in place: `BaselineOf*.class.st` files in Tonel, and in FileTree the instance
method files of `BaselineOf*.class` directories, such as
`BaselineOfX.package/BaselineOfX.class/instance/baseline..st`, keeping their protocol line.
"
Class {
	#name : #MPinDirectoryProject,
	#superclass : #MPinProject,
	#instVars : [
		'directory'
	],
	#category : #'MetacelloPin-Core'
}

{ #category : #'instance creation' }
MPinDirectoryProject class >> on: aFileReference [

	^ self new
		  directory: aFileReference;
		  yourself
]

{ #category : #accessing }
MPinDirectoryProject >> baselineFiles [
	"Answer the Tonel class files of my baselines."

	^ self sorted: (self checkedDirectory allChildrenMatching: 'BaselineOf*.class.st')
]

{ #category : #private }
MPinDirectoryProject >> checkedDirectory [

	directory isDirectory ifFalse: [
		^ MPinError signal: 'not a directory: ' , directory fullName ].
	^ directory
]

{ #category : #private }
MPinDirectoryProject >> classNameOfFileTreeMethod: aFile [

	^ aFile parent parent basename allButLast: '.class' size
]

{ #category : #accessing }
MPinDirectoryProject >> fileTreeMethodFiles [
	"Answer the FileTree instance method files of my baselines."

	^ self sorted: ((self checkedDirectory allChildrenMatching: '*.st') select: [ :each |
			   each parent basename = 'instance' and: [
				   | classDirectory |
				   classDirectory := each parent parent basename.
				   (classDirectory beginsWith: 'BaselineOf') and: [
					   classDirectory endsWith: '.class' ] ] ])
]

{ #category : #private }
MPinDirectoryProject >> sorted: aCollection [

	^ aCollection sorted: [ :a :b | a fullName < b fullName ]
]

{ #category : #accessing }
MPinDirectoryProject >> directory: aFileReference [

	directory := aFileReference
]

{ #category : #accessing }
MPinDirectoryProject >> occurrences [

	^ (self baselineFiles flatCollect: [ :each |
		   self scanner scanTonelString: each contents ])
	  , (self fileTreeMethodFiles flatCollect: [ :each |
			   self scanner
				   scanFileTreeMethod: each contents
				   owner: (self classNameOfFileTreeMethod: each) ])
]

{ #category : #private }
MPinDirectoryProject >> bodyOf: aMethodSource in: aFileSource [
	"Answer aMethodSource without its selector line, with the line endings of aFileSource
	(CRLF or LF). The Tonel parser answers sources with CR line endings, which would not
	match the text in the file."

	| lineEnding |
	lineEnding := (aFileSource includesSubstring: String crlf)
		              ifTrue: [ String crlf ]
		              ifFalse: [ String lf ].
	^ lineEnding join: aMethodSource lines allButFirst
]

{ #category : #private }
MPinDirectoryProject >> rewrite: aFile with: aRewriter [

	| original source occurrences |
	original := aFile contents.
	source := original.
	occurrences := OrderedCollection new.
	(self scanner tonelMethodsIn: original) do: [ :each |
			source := self
				          rewriteMethod: each
				          in: source
				          with: aRewriter
				          into: occurrences ].
	source = original ifFalse: [ self write: source to: aFile ].
	^ occurrences
]

{ #category : #private }
MPinDirectoryProject >> rewriteMethod: aDefinition in: aSource with: aRewriter into: aCollection [

	| found pinned |
	found := self scanner
		         scanMethodSource: aDefinition source
		         owner: aDefinition className.
	aCollection addAll: found.
	pinned := aRewriter pinSource: aDefinition source occurrences: found.
	pinned = aDefinition source ifTrue: [ ^ aSource ].
	^ self
		  replaceBody: (self bodyOf: aDefinition source in: aSource)
		  with: (self bodyOf: pinned in: aSource)
		  in: aSource
		  occurrences: found
]

{ #category : #private }
MPinDirectoryProject >> rewriteFileTree: aFile with: aRewriter [

	| contents header source found rewritten |
	contents := aFile contents.
	header := contents first: (MPinScanner fileTreeHeaderSizeIn: contents).
	source := contents allButFirst: header size.
	found := self scanner
		         scanMethodSource: source
		         owner: (self classNameOfFileTreeMethod: aFile).
	rewritten := aRewriter pinSource: source occurrences: found.
	rewritten = source ifFalse: [ self write: header , rewritten to: aFile ].
	^ found
]

{ #category : #private }
MPinDirectoryProject >> rewriteWith: aRewriter [

	^ (self baselineFiles flatCollect: [ :each | self rewrite: each with: aRewriter ])
	  , (self fileTreeMethodFiles flatCollect: [ :each |
			   self rewriteFileTree: each with: aRewriter ])
]

{ #category : #private }
MPinDirectoryProject >> replaceBody: anOldBody with: aNewBody in: aSource occurrences: aCollection [
	"Answer aSource with anOldBody replaced by aNewBody. If anOldBody is not found exactly
	once, answer aSource unchanged and set an error on the occurrences that were pinned or
	updated, rather than guess which copy to replace."

	| index |
	index := aSource indexOfSubCollection: anOldBody.
	(index > 0 and: [
		 (aSource indexOfSubCollection: anOldBody startingAt: index + 1) = 0 ]) ifTrue: [
		^ aSource copyReplaceFrom: index to: index + anOldBody size - 1 with: aNewBody ].
	aCollection do: [ :each |
			(each resolvedSha notNil or: [ each appliedUpdate notNil ]) ifTrue: [
				each errorMessage: 'method body is not unique in the file; not rewritten' ] ].
	^ aSource
]

{ #category : #private }
MPinDirectoryProject >> write: aString to: aFile [
	"Write through a temporary file next to aFile so that a failed write cannot leave a
	truncated baseline."

	| temporary |
	temporary := aFile parent / (aFile basename , '.metacello-pin.tmp').
	temporary ensureDelete.
	temporary writeStreamDo: [ :stream | stream nextPutAll: aString ].
	aFile ensureDelete.
	temporary moveTo: aFile
]
