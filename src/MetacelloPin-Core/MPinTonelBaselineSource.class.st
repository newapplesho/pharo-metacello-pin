"
I am a baseline in a Tonel file, such as `BaselineOfX/BaselineOfX.class.st`.
"
Class {
	#name : #MPinTonelBaselineSource,
	#superclass : #MPinFileBaselineSource,
	#category : #'MetacelloPin-Core-Reading'
}

{ #category : #testing }
MPinTonelBaselineSource class >> canRead: aFileReference [

	| basename |
	basename := aFileReference basename.
	^ (basename beginsWith: 'BaselineOf') and: [
		  (basename endsWith: '.class.st') and: [
			  basename size > 'BaselineOf.class.st' size and: [ aFileReference isFile ] ] ]
]

{ #category : #private }
MPinTonelBaselineSource >> bodyOf: aMethodSource in: aFileSource [
	"Answer aMethodSource without its selector line, with the line endings of aFileSource
	(CRLF or LF). The Tonel parser answers sources with CR line endings, which would not
	match the text in the file."

	| lineEnding |
	lineEnding := (aFileSource includesSubstring: String crlf)
		              ifTrue: [ String crlf ]
		              ifFalse: [ String lf ].
	^ lineEnding join: aMethodSource lines allButFirst
]

{ #category : #accessing }
MPinTonelBaselineSource >> className [

	^ file basename withoutSuffix: '.class.st'
]

{ #category : #accessing }
MPinTonelBaselineSource >> methods [

	^ (self parse: [ :scanner | scanner tonelMethodSourcesIn: file contents ]) collect: [
		  :each | self methodFrom: each ]
]

{ #category : #private }
MPinTonelBaselineSource >> parse: aBlock [
	"Answer what aBlock answers for a scanner. Name my file if it cannot be parsed."

	^ [ aBlock value: MPinScanner new ]
		  on: MPinError
		  do: [ :error |
			  MPinError signal: 'cannot read ' , file fullName , ': ' , error messageText ]
]

{ #category : #private }
MPinTonelBaselineSource >> replaceBody: anOldBody with: aNewBody in: aSource occurrences: aCollection [
	"Answer aSource with anOldBody replaced by aNewBody. If anOldBody is not found exactly
	once, answer aSource unchanged and mark the occurrences that were changed as failed,
	rather than guess which copy to replace."

	| index |
	index := aSource indexOfSubCollection: anOldBody.
	(index > 0 and: [
		 (aSource indexOfSubCollection: anOldBody startingAt: index + 1) = 0 ]) ifTrue: [
		^ aSource copyReplaceFrom: index to: index + anOldBody size - 1 with: aNewBody ].
	(aCollection select: [ :each | each wasChanged ]) do: [ :each |
		each failWith: 'method body is not unique in the file; not rewritten' ].
	^ aSource
]

{ #category : #accessing }
MPinTonelBaselineSource >> repository [

	^ 'tonel://' , file parent parent fullName
]

{ #category : #private }
MPinTonelBaselineSource >> rewriteMethod: aMethod in: aSource with: aRewriter into: aCollection [

	| found rewritten |
	found := aMethod occurrences.
	aCollection addAll: found.
	rewritten := aRewriter pinSource: aMethod source occurrences: found.
	rewritten = aMethod source ifTrue: [ ^ aSource ].
	^ self
		  replaceBody: (self bodyOf: aMethod source in: aSource)
		  with: (self bodyOf: rewritten in: aSource)
		  in: aSource
		  occurrences: found
]

{ #category : #rewriting }
MPinTonelBaselineSource >> rewriteWith: aRewriter [

	| original rewritten occurrences |
	original := file contents.
	occurrences := OrderedCollection new.
	rewritten := self methods inject: original into: [ :source :each |
		             self rewriteMethod: each in: source with: aRewriter into: occurrences ].
	rewritten = original ifFalse: [ file mpinReplaceContents: rewritten ].
	^ occurrences
]

{ #category : #accessing }
MPinTonelBaselineSource >> superclassName [

	^ self parse: [ :scanner | scanner superclassNameIn: file contents ]
]
