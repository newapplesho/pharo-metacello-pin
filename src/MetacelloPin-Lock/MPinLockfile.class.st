"
I am the content of `metacello.lock`: a dependency graph with a commit for each project.

- `baselines` are the `MPinBaseline`s of the project itself, with their `MPinDependency`s.
- `projects` are the `MPinLockEntry`s: the projects they need, their commits and their own
  dependencies.
- `directory` is where the baselines are, relative to the file.

The graph has the requests for every platform, so it does not depend on the Pharo version
that made it. `plan` and `planFor:` answer what to load on the platform of this image, and
`isUpToDateWith:` whether every request there has a commit. Projects that only another
platform needs are in the file once `lock` has run there.

`ston` is the text of the file, sorted by name so that diffs stay small.
`MPinLockfileReader` reads it back. `script` is the lock script of my `plan`.
"
Class {
	#name : #MPinLockfile,
	#superclass : #Object,
	#instVars : [
		'baselines',
		'projects',
		'directory',
		'platformAttributes',
		'notices',
		'plan'
	],
	#category : #'MetacelloPin-Lock'
}

{ #category : #'instance creation' }
MPinLockfile class >> baselines: aCollectionOfBaselines projects: aCollection [

	^ self new
		  setBaselines: aCollectionOfBaselines projects: aCollection;
		  yourself
]

{ #category : #accessing }
MPinLockfile class >> fileName [

	^ 'metacello.lock'
]

{ #category : #accessing }
MPinLockfile class >> formatVersion [
	"The #version in metacello.lock. Increase it when older versions of metacello-pin can no
	longer read the file."

	^ 1
]

{ #category : #'instance creation' }
MPinLockfile class >> fromString: aString [
	"Answer the lockfile in aString, the contents of a metacello.lock, or signal MPinError."

	^ MPinLockfileReader new read: aString
]

{ #category : #accessing }
MPinLockfile >> baselines [

	^ baselines
]

{ #category : #comparing }
MPinLockfile >> changesFrom: aLockfile [
	"Answer one line for each project added, updated or removed since aLockfile (nil if there
	was none)."

	| old lines |
	old := aLockfile ifNil: [ OrderedCollection new ] ifNotNil: [
		       aLockfile projects asOrderedCollection ].
	lines := OrderedCollection new.
	projects do: [ :each |
			| previous |
			previous := self counterpartOf: each in: old.
			previous
				ifNil: [ lines add: 'added ' , each printString ]
				ifNotNil: [
						old remove: previous.
						previous pinnedUrl = each pinnedUrl ifFalse: [
							lines add:
								'updated ' , previous printString , ' -> ' , each description ] ] ].
	^ lines , (old collect: [ :each | 'removed ' , each name ])
]

{ #category : #private }
MPinLockfile >> counterpartOf: anEntry in: aCollectionOfEntries [
	"Answer the entry for the same request, or else one with the same name whose request is
	gone, or nil."

	^ aCollectionOfEntries
		  detect: [ :each | each name = anEntry name and: [ each reference url = anEntry reference url ] ]
		  ifNone: [
				  aCollectionOfEntries
					  detect: [ :each |
							  each name = anEntry name and: [
								  projects noneSatisfy: [ :other |
									  other name = each name and: [ other reference url = each reference url ] ] ] ]
					  ifNone: [ nil ] ]
]

{ #category : #accessing }
MPinLockfile >> directory [

	^ directory ifNil: [ '.' ]
]

{ #category : #accessing }
MPinLockfile >> directory: aString [

	directory := aString
]

{ #category : #accessing }
MPinLockfile >> entries [
	"Answer the projects to load on this platform, dependencies first."

	^ self plan entries
]

{ #category : #accessing }
MPinLockfile >> entryFor: aDependency [

	^ projects detect: [ :each | each isFor: aDependency ] ifNone: [ nil ]
]

{ #category : #accessing }
MPinLockfile >> entryNamed: aString [

	^ self plan entryNamed: aString
]

{ #category : #testing }
MPinLockfile >> isReadInFull [
	"Answer whether the baseline of every project to load on this platform could be read."

	^ self plans allSatisfy: [ :each |
		  each entries allSatisfy: [ :entry | entry warning isNil ] ]
]

{ #category : #testing }
MPinLockfile >> isUpToDateWith: aCollectionOfBaselines [
	"Answer whether the baselines of the project are still the ones I was made from, and every
	request on this platform has a commit. No need to use the network: the rest of the
	graph is fixed by the commits."

	^ (self hasBaselines: aCollectionOfBaselines) and: [ self missing isEmpty ]
]

{ #category : #testing }
MPinLockfile >> hasBaselines: aCollectionOfBaselines [

	^ baselines size = aCollectionOfBaselines size and: [
		  aCollectionOfBaselines allSatisfy: [ :each |
			  baselines anySatisfy: [ :other | other isSameAs: each ] ] ]
]

{ #category : #accessing }
MPinLockfile >> missing [
	"Answer the requests without a commit, for any choice of baseline to load."

	^ self plans flatCollect: [ :each | each missing ] as: Set
]

{ #category : #accessing }
MPinLockfile >> notices [
	"Answer warnings about the last change, which are not in the file."

	^ notices ifNil: [ #(  ) ]
]

{ #category : #accessing }
MPinLockfile >> notices: aCollection [

	notices := aCollection
]

{ #category : #accessing }
MPinLockfile >> plan [
	"Answer the plan for all my baselines together."

	^ plan ifNil: [ plan := self planForAll: (baselines collect: [ :each | each name ]) ]
]

{ #category : #accessing }
MPinLockfile >> planFor: aBaselineName [

	^ self planForAll: { aBaselineName }
]

{ #category : #private }
MPinLockfile >> planForAll: aCollectionOfNames [

	^ MPinLockWalker
		  planFor: aCollectionOfNames asArray
		  of: baselines
		  platform: self platformAttributes
		  entries: [ :each | self entryFor: each ]
]

{ #category : #accessing }
MPinLockfile >> plans [
	"Answer the plan for all baselines and the one for each."

	^ { self plan } , (baselines collect: [ :each | self planFor: each name ])
]

{ #category : #accessing }
MPinLockfile >> platformAttributes [

	^ platformAttributes ifNil: [ platformAttributes := MPinPlatforms imageAttributes ]
]

{ #category : #accessing }
MPinLockfile >> platformAttributes: aCollection [

	platformAttributes := aCollection.
	plan := nil
]

{ #category : #printing }
MPinLockfile >> printOn: aStream [
	"Print as the lock script, so Print it in a Playground shows the script."

	aStream nextPutAll: self script
]

{ #category : #accessing }
MPinLockfile >> projects [
	"Answer every entry, for all platforms, sorted by name."

	^ projects
]

{ #category : #printing }
MPinLockfile >> script [

	^ self plan script
]

{ #category : #initialization }
MPinLockfile >> setBaselines: aCollectionOfBaselines projects: aCollection [

	baselines := aCollectionOfBaselines asArray sorted: [ :a :b | a name < b name ].
	projects := aCollection asArray sorted: [ :a :b |
		            a name = b name
			            ifTrue: [ a reference url <= b reference url ]
			            ifFalse: [ a name < b name ] ]
]

{ #category : #accessing }
MPinLockfile >> skipped [

	^ self plan skipped
]

{ #category : #printing }
MPinLockfile >> ston [
	"Answer the text of metacello.lock."

	^ String streamContents: [ :stream |
			  (STONWriter on: stream)
				  prettyPrint: true;
				  newLine: String lf;
				  referencePolicy: #ignore;
				  nextPut: self.
			  stream lf ]
]

{ #category : #'ston-core' }
MPinLockfile >> stonOn: aStonWriter [

	| map |
	map := OrderedDictionary new.
	map
		at: #generatedBy put: 'metacello-pin. Do not edit by hand.';
		at: #version put: self class formatVersion;
		at: #directory put: self directory;
		at: #baselines put: baselines;
		at: #projects put: projects.
	aStonWriter encodeMap: map
]

{ #category : #accessing }
MPinLockfile >> warnings [

	^ self notices , self plan warnings
]

{ #category : #writing }
MPinLockfile >> writeStonTo: aFile [
	"Write metacello.lock, unless aFile already has this content."

	| text |
	text := self ston.
	(aFile exists and: [ aFile contents = text ]) ifFalse: [ aFile mpinReplaceContents: text ]
]

{ #category : #writing }
MPinLockfile >> writeTo: aFile [
	"Write the lock script."

	aFile mpinReplaceContents: self script
]
