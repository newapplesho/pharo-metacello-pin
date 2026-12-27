"
I walk a dependency graph breadth-first from one or more baselines of the project, the
roots, choose one `MPinLockEntry` for each name, and answer the result as an `MPinLockPlan`.

- I ignore a request for another platform, and one that a more specific `spec for:` block in
  the same baseline replaces.
- When two baselines ask for different versions, the one closest to the root wins and the
  plan gets a warning.
- A package (`spec package:with:`) gets no entry. If its baseline names it by SHA, it goes
  into the plan's `packages`, otherwise the plan gets a warning.
- A root is loaded from disk, also when a dependency asks for it on its host, or a
  baseline names its sibling with a local repository.

`entrySource` answers the entry for an `MPinDependency`, or nil. It is a lookup when I read a
finished `MPinLockfile`, and uses the network when `MPinLocker` makes one. Both follow the same
rules, so a lockfile means the same when it is read.
"
Class {
	#name : #MPinLockWalker,
	#superclass : #Object,
	#instVars : [
		'rootNames',
		'baselines',
		'platformAttributes',
		'entrySource',
		'queue',
		'visitedBaselines',
		'plan'
	],
	#category : #'MetacelloPin-Lock'
}

{ #category : #walking }
MPinLockWalker class >> planFor: aCollectionOfNames of: aCollectionOfBaselines platform: aCollectionOfAttributes entries: aBlock [
	"Answer the MPinLockPlan to load the baselines with these names. aCollectionOfBaselines
	are all MPinBaselines of the project."

	^ self new
		  setRoots: aCollectionOfNames
			  of: aCollectionOfBaselines
			  platform: aCollectionOfAttributes
			  entries: aBlock;
		  walk
]

{ #category : #private }
MPinLockWalker >> add: anEntry inLoadOrderTo: anOrder visited: aSet [
	"Add anEntry to anOrder after its dependencies, depth-first. aSet holds the visited names
	and breaks dependency cycles."

	(aSet includes: anEntry name) ifTrue: [ ^ self ].
	aSet add: anEntry name.
	(self requestsIn: anEntry dependencies) do: [ :each |
		(plan entryNamed: each name) ifNotNil: [ :entry |
			self add: entry inLoadOrderTo: anOrder visited: aSet ] ].
	anOrder add: anEntry
]

{ #category : #private }
MPinLockWalker >> checkConflict: aDependency requiredBy: aString [

	| entry |
	entry := plan entryNamed: aDependency name.
	(entry isFor: aDependency) ifTrue: [ ^ self ].
	plan addUnused: aDependency.
	entry pinnedUrl = aDependency repository ifTrue: [ ^ self ].
	plan warn: 'conflict: ' , aDependency name , ' requested as ' , aDependency repository
		, ' by ' , aString , '; keeping ' , entry reference url , ' at ' , (entry sha first: 7)
]

{ #category : #private }
MPinLockWalker >> follow: aCollectionOfDependencies requiredBy: aString [

	| requests |
	requests := self requestsIn: aCollectionOfDependencies.
	aCollectionOfDependencies do: [ :each |
			(requests includes: each) ifFalse: [ plan addUnused: each ].
			(each appliesTo: platformAttributes) ifFalse: [
				plan skip: each requiredBy: aString ] ].
	requests do: [ :each | queue add: aString -> each ]
]

{ #category : #private }
MPinLockWalker >> inLoadOrder: aCollectionOfEntries [
	"Answer the entries, each after the entries it depends on."

	| order visited |
	order := OrderedCollection new.
	visited := Set new.
	(aCollectionOfEntries asArray sorted: [ :a :b | a name < b name ]) do: [ :each |
		self add: each inLoadOrderTo: order visited: visited ].
	^ order
]

{ #category : #private }
MPinLockWalker >> isRoot: aDependency [
	"The published copy of the project being loaded never replaces it. With several roots, a
	sibling on GitHub is a dependency like any other."

	^ rootNames size = 1 and: [ rootNames first = aDependency name ]
]

{ #category : #private }
MPinLockWalker >> requestsIn: aCollectionOfDependencies [
	"Answer the dependencies Metacello reads on my platform, at most one for each name: the
	most specific, and of equally specific ones the last."

	| applicable |
	applicable := aCollectionOfDependencies select: [ :each |
		              each appliesTo: platformAttributes ].
	^ applicable select: [ :each |
		  each name = '-' or: [
			  each == (self winnerIn: (applicable select: [ :other | other name = each name ])) ] ]
]

{ #category : #initialization }
MPinLockWalker >> setRoots: aCollectionOfNames of: aCollectionOfBaselines platform: aCollectionOfAttributes entries: aBlock [

	rootNames := aCollectionOfNames.
	baselines := aCollectionOfBaselines.
	platformAttributes := aCollectionOfAttributes.
	entrySource := aBlock.
	queue := OrderedCollection new.
	visitedBaselines := IdentitySet new.
	plan := MPinLockPlan new
]

{ #category : #private }
MPinLockWalker >> visit: aDependency requiredBy: aString [

	| entry |
	aDependency isPackage ifTrue: [
			^ aDependency isLockable
				  ifTrue: [ plan addPackage: aDependency ]
				  ifFalse: [ self warnNotLocked: aDependency requiredBy: aString ] ].
	(self isRoot: aDependency) ifTrue: [
		^ plan requireRoot: aDependency name by: aString ].
	aDependency isLockable ifFalse: [
		^ self visitUnlockable: aDependency requiredBy: aString ].
	(plan entryNamed: aDependency name) ifNotNil: [
		^ self checkConflict: aDependency requiredBy: aString ].
	entry := entrySource value: aDependency.
	entry ifNil: [ ^ plan addMissing: aDependency requiredBy: aString ].
	plan add: entry requiredBy: aString.
	self follow: entry dependencies requiredBy: entry name
]

{ #category : #private }
MPinLockWalker >> visitBaseline: aBaseline [

	(visitedBaselines includes: aBaseline) ifTrue: [ ^ self ].
	visitedBaselines add: aBaseline.
	self follow: aBaseline dependencies requiredBy: 'root'
]

{ #category : #private }
MPinLockWalker >> visitUnlockable: aDependency requiredBy: aString [

	baselines
		detect: [ :each | each name = aDependency name ]
		ifFound: [ :each | ^ self visitBaseline: each ].
	self warnNotLocked: aDependency requiredBy: aString
]

{ #category : #walking }
MPinLockWalker >> walk [

	baselines do: [ :each |
		(rootNames includes: each name) ifTrue: [ self visitBaseline: each ] ].
	[ queue isEmpty ] whileFalse: [
			| request |
			request := queue removeFirst.
			self visit: request value requiredBy: request key ].
	plan entries: (self inLoadOrder: plan entries).
	^ plan
]

{ #category : #private }
MPinLockWalker >> warnNotLocked: aDependency requiredBy: aString [

	plan warn: 'not locked: ' , aDependency name , ', required by ' , aString , ' ('
		, aDependency notLocked , ')'
]

{ #category : #private }
MPinLockWalker >> winnerIn: aCollectionOfDependencies [

	^ aCollectionOfDependencies inject: aCollectionOfDependencies first into: [ :best :each |
		  (each specificityOn: platformAttributes) >= (best specificityOn: platformAttributes)
			  ifTrue: [ each ]
			  ifFalse: [ best ] ]
]
