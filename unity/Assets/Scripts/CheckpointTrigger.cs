using UnityEngine;

[RequireComponent(typeof(Collider))]
public class CheckpointTrigger : MonoBehaviour
{
    [SerializeField] private string checkpointId;
    [SerializeField] private string playerTag = "Player";

    private void Reset()
    {
        GetComponent<Collider>().isTrigger = true;
        if (string.IsNullOrWhiteSpace(checkpointId))
        {
            checkpointId = gameObject.name;
        }
    }

    private void OnTriggerEnter(Collider other)
    {
        if (!other.transform.root.CompareTag(playerTag))
        {
            return;
        }

        if (ChallengeManager.Instance == null)
        {
            Debug.LogError("ChallengeManager is missing from the active game.");
            return;
        }

        string id = string.IsNullOrWhiteSpace(checkpointId)
            ? gameObject.name
            : checkpointId;
        ChallengeManager.Instance.OnCheckpointReached(id);
    }
}
