Extension { #name : #MPinOccurrence }

{ #category : #'*MetacelloPin-Lock' }
MPinOccurrence >> asDependency [

	^ (MPinDependency
		   name: (projectName ifNil: [ '-' ])
		   repository: self requestedRepository)
		  platforms: self platforms simplified;
		  notLocked: self notLockedReason;
		  isPackage: self isPackage;
		  yourself
]

{ #category : #'*MetacelloPin-Lock' }
MPinOccurrence class >> dependenciesIn: aCollection [
	"Answer what aCollection of occurrences asks for, as MPinDependencies. Those outside any
	spec for: block come first, because Metacello prefers one in a #common block, and
	MPinLockWalker the later one. For the same reason the last of several equal requests
	stays."

	| dependencies outside |
	dependencies := aCollection.
	outside := dependencies select: [ :each | each platforms isEmpty ].
	^ (outside , (dependencies reject: [ :each | each platforms isEmpty ]) collect: [ :each |
		   each asDependency ]) asOrderedCollection reversed removeDuplicates reversed
]

{ #category : #'*MetacelloPin-Lock' }
MPinOccurrence >> notLockedReason [
	"Answer why lock cannot fix my version, or nil if it can. A package is fixed only if its
	baseline names it by SHA."

	^ self unsupportedReason ifNil: [
		  (self isPackage and: [ self isPinned not ]) ifTrue: [
			  'Metacello cannot lock a package from another repository; pin it in its baseline' ] ]
]

{ #category : #'*MetacelloPin-Lock' }
MPinOccurrence >> requestedRepository [
	"Answer my repository description, with a SHA in lowercase."

	reference ifNil: [ ^ '(computed)' ].
	^ self isPinned
		  ifTrue: [ reference pinnedTo: self pinnedSha ]
		  ifFalse: [ reference url ]
]
