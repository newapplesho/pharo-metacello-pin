"
I test `MPinDirectoryProject` on Tonel files in an in-memory file system: which strings `pin`
rewrites and whether the result is still valid Tonel.
"
Class {
	#name : #MPinDirectoryProjectTest,
	#superclass : #TestCase,
	#instVars : [
		'root',
		'file'
	],
	#category : #'MetacelloPin-Tests'
}

{ #category : #running }
MPinDirectoryProjectTest >> project [

	^ MPinDirectoryProject on: root
]

{ #category : #running }
MPinDirectoryProjectTest >> setUp [

	super setUp.
	root := FileSystem memory / 'src'.
	(root / 'BaselineOfSample') ensureCreateDirectory.
	file := root / 'BaselineOfSample' / 'BaselineOfSample.class.st'.
	file writeStreamDo: [ :stream | stream nextPutAll: MPinTestFixtures tonelSample ]
]

{ #category : #'tests-files' }
MPinDirectoryProjectTest >> testOccurrences [

	self assert: self project occurrences size equals: 4
]

{ #category : #'tests-files' }
MPinDirectoryProjectTest >> testPinRewritesOnlyLiterals [

	| before after |
	before := file contents.
	self project pinWith: MPinTestFixtures stubResolver.
	after := file contents.
	self assert: after lines size equals: before lines size.
	self assert: (after includesSubstring: MPinTestFixtures shaA , '/src'' "main"').
	self assert: (self project occurrences count: [ :each | each needsPin ]) equals: 0
]

{ #category : #'tests-files' }
MPinDirectoryProjectTest >> testPinnedFileIsStillValidTonel [

	self project pinWith: MPinTestFixtures stubResolver.
	self assert: (MPinScanner new scanTonelString: file contents) size equals: 4
]

{ #category : #'tests-files' }
MPinDirectoryProjectTest >> testSameUrlInClassCommentIsNotRewritten [

	| comment |
	comment := '"
I load ''github://newapplesho/aws-sdk-smalltalk/src'' by default.
"
'.
	file ensureDelete.
	file writeStreamDo: [ :stream |
		stream nextPutAll: comment , MPinTestFixtures tonelSample ].
	self project pinWith: MPinTestFixtures stubResolver.
	self assert: (file contents beginsWith: comment).
	self assert: (MPinScanner new scanTonelString: file contents) size equals: 4.
	self assert: (self project occurrences count: [ :each | each needsPin ]) equals: 0
]

{ #category : #'tests-files' }
MPinDirectoryProjectTest >> testNoTemporaryFileIsLeft [

	self project pinWith: MPinTestFixtures stubResolver.
	self assert: (root / 'BaselineOfSample') children size equals: 1
]
